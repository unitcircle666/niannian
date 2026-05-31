# 崩溃日志收集（单 Sentry）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 给念念接入单一 Sentry 崩溃上报，默认开、可在设置关闭、首启隐私同意后才初始化，数据最小化且合规披露。

**Architecture:** `Core/CrashReporting/` 暴露门面单例 `CrashReporter`，`bootIfAllowed(consented:enabled:)` 幂等，门控判断抽成纯函数 `CrashReporterGate`。在 `ContentView.task` 调 boot；首启 Guide 末页置 `privacy.consented`；设置页开关绑 `settings.crashReporting`。Sentry 经 SwiftPM 引入，`sendDefaultPii=false` 且不带任何提醒内容。

**Tech Stack:** Swift 5.9 / SwiftUI / iOS 17 / XcodeGen / sentry-cocoa (SPM) / XCTest。

**前置（人工，先做）：** 在 sentry.io 建一个 iOS 项目，拿到 DSN（形如 `https://<key>@o<org>.ingest.sentry.io/<project>`）。DSN 非密钥（公开 ingest key），可入库。Task 3 填入。

---

## 文件结构

新建：
- `Niannian/Core/CrashReporting/CrashReporterGate.swift` — 纯函数门控 `shouldBoot(consented:enabled:)`
- `Niannian/Core/CrashReporting/CrashReporter.swift` — 门面单例 `bootIfAllowed`，初始化 Sentry
- `NiannianTests/CrashReporterGateTests.swift` — 门控真值表
- `NiannianTests/CrashReporterTests.swift` — 幂等/门控行为
- `scripts/upload_dsyms.sh` — sentry-cli 上传 dSYM

修改：
- `project.yml` — 加 Sentry SPM 包与依赖
- `Niannian/ContentView.swift` — `.task` + `.onChange` 触发 boot，加两个 AppStorage 标志
- `Niannian/Features/Guide/GuideView.swift` — 末页隐私同意提示 + 置 `privacy.consented`
- `Niannian/Features/Settings/SettingsView.swift` — 「诊断」section + 开关 + footer
- `Niannian/Resources/Localizable.xcstrings` — 4 个新 key × 8 语言
- `Niannian/Resources/PrivacyInfo.xcprivacy` — 申报 Crash Data / Other Diagnostic Data
- `landing/privacy.html` — 崩溃诊断条款 + 第三方 SDK 目录
- `AppStoreMetadata/SUBMISSION_CHECKLIST.md` — 改「全选 Data Not Collected」
- `CLAUDE.md` — 改隐私定位表述

---

## Task 1: 引入 Sentry SPM 依赖

**Files:**
- Modify: `project.yml:20-36`

- [ ] **Step 1: 在 packages 加 Sentry**

把 `project.yml` 的 `packages:` 段（当前只有 ZIPFoundation）改为：

```yaml
packages:
  ZIPFoundation:
    url: https://github.com/weichsel/ZIPFoundation
    from: 0.9.0
  Sentry:
    url: https://github.com/getsentry/sentry-cocoa
    from: 8.0.0
```

- [ ] **Step 2: 给 Niannian target 加依赖**

把 target `Niannian` 的 `dependencies:` 段（当前只有 ZIPFoundation）改为：

```yaml
    dependencies:
      - package: ZIPFoundation
        product: ZIPFoundation
      - package: Sentry
        product: Sentry
```

- [ ] **Step 3: 重新生成并构建验证包解析**

Run: `make build`
Expected: 构建成功，日志含 Sentry 包解析（`Resolved source packages` 出现 sentry-cocoa），无 `No such module 'Sentry'`。

- [ ] **Step 4: Commit**

```bash
git add project.yml
git commit -m "build: 引入 Sentry SPM 依赖（崩溃上报）

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 2: 门控纯函数 CrashReporterGate

**Files:**
- Create: `Niannian/Core/CrashReporting/CrashReporterGate.swift`
- Test: `NiannianTests/CrashReporterGateTests.swift`

- [ ] **Step 1: 写失败测试**

`NiannianTests/CrashReporterGateTests.swift`：

```swift
import XCTest
@testable import Niannian

/// 验证崩溃上报门控真值表：仅「已同意且开关开」才允许初始化。
final class CrashReporterGateTests: XCTestCase {
    func test_shouldBoot_onlyWhen_consentedAndEnabled() {
        XCTAssertTrue(CrashReporterGate.shouldBoot(consented: true, enabled: true))
        XCTAssertFalse(CrashReporterGate.shouldBoot(consented: true, enabled: false))
        XCTAssertFalse(CrashReporterGate.shouldBoot(consented: false, enabled: true))
        XCTAssertFalse(CrashReporterGate.shouldBoot(consented: false, enabled: false))
    }
}
```

- [ ] **Step 2: 跑测试确认失败**

Run: `xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 16' test -only-testing:NiannianTests/CrashReporterGateTests`
Expected: 编译失败 `cannot find 'CrashReporterGate' in scope`。

- [ ] **Step 3: 写最小实现**

`Niannian/Core/CrashReporting/CrashReporterGate.swift`：

```swift
/// 崩溃上报初始化门控。纯函数，便于单测，不触碰 SDK 或持久层。
enum CrashReporterGate {

    /// 是否允许初始化崩溃上报 SDK。
    /// - Parameters:
    ///   - consented: 用户是否已在首启同意隐私政策。
    ///   - enabled: 设置页「崩溃诊断」开关是否打开。
    /// - Returns: 仅二者皆真时为 `true`。
    static func shouldBoot(consented: Bool, enabled: Bool) -> Bool {
        consented && enabled
    }
}
```

- [ ] **Step 4: 跑测试确认通过**

Run: `xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 16' test -only-testing:NiannianTests/CrashReporterGateTests`
Expected: PASS（4 断言）。

- [ ] **Step 5: Commit**

```bash
git add Niannian/Core/CrashReporting/CrashReporterGate.swift NiannianTests/CrashReporterGateTests.swift
git commit -m "feat: 崩溃上报门控纯函数 + 单测

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 3: 门面 CrashReporter（幂等 + 初始化 Sentry）

**Files:**
- Create: `Niannian/Core/CrashReporting/CrashReporter.swift`
- Test: `NiannianTests/CrashReporterTests.swift`

- [ ] **Step 1: 写失败测试**

`NiannianTests/CrashReporterTests.swift`：

```swift
import XCTest
@testable import Niannian

/// 验证门面：满足门控才启动，且启动只发生一次（幂等）。
/// 注入 startSentry 闭包，避免触真实 SDK。
@MainActor
final class CrashReporterTests: XCTestCase {

    func test_boot_startsOnce_whenAllowed() {
        var count = 0
        let reporter = CrashReporter(startSentry: { count += 1 })
        reporter.bootIfAllowed(consented: true, enabled: true)
        reporter.bootIfAllowed(consented: true, enabled: true)
        XCTAssertEqual(count, 1)
    }

    func test_boot_doesNotStart_whenNotConsented() {
        var count = 0
        let reporter = CrashReporter(startSentry: { count += 1 })
        reporter.bootIfAllowed(consented: false, enabled: true)
        XCTAssertEqual(count, 0)
    }

    func test_boot_doesNotStart_whenDisabled() {
        var count = 0
        let reporter = CrashReporter(startSentry: { count += 1 })
        reporter.bootIfAllowed(consented: true, enabled: false)
        XCTAssertEqual(count, 0)
    }
}
```

- [ ] **Step 2: 跑测试确认失败**

Run: `xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 16' test -only-testing:NiannianTests/CrashReporterTests`
Expected: 编译失败 `cannot find 'CrashReporter' in scope`。

- [ ] **Step 3: 写实现**

`Niannian/Core/CrashReporting/CrashReporter.swift`：

```swift
import Sentry

/// 崩溃上报门面。全局单例 `shared`，`bootIfAllowed` 幂等：
/// 仅当用户已同意隐私政策且开关打开时初始化 Sentry，且整生命周期只初始化一次。
/// startSentry 可注入，便于单测不触真实 SDK。
@MainActor
final class CrashReporter {

    /// App 运行期共用的单例。
    static let shared = CrashReporter()

    /// 实际启动 SDK 的动作；生产默认 `defaultStart`，测试可注入桩。
    private let startSentry: () -> Void

    /// 是否已启动，保证幂等。
    private var started = false

    /// - Parameter startSentry: 启动 SDK 的闭包，默认走真实 Sentry 初始化。
    init(startSentry: @escaping () -> Void = CrashReporter.defaultStart) {
        self.startSentry = startSentry
    }

    /// 满足门控则启动崩溃上报，已启动直接返回。
    /// - Parameters:
    ///   - consented: 用户是否已同意隐私政策（首启同意门）。
    ///   - enabled: 设置页开关状态。
    func bootIfAllowed(consented: Bool, enabled: Bool) {
        guard !started, CrashReporterGate.shouldBoot(consented: consented, enabled: enabled) else { return }
        started = true
        startSentry()
    }

    /// 真实 Sentry 初始化：数据最小化——不带 PII、不留面包屑、不采性能，
    /// 绝不上报任何用户提醒内容。DSN 为公开 ingest key，可入库。
    private static func defaultStart() {
        SentrySDK.start { options in
            options.dsn = dsn
            options.sendDefaultPii = false
            options.tracesSampleRate = 0.0
            options.enableAutoPerformanceTracing = false
            options.maxBreadcrumbs = 0
            options.beforeBreadcrumb = { _ in nil }
        }
    }

    /// Sentry 项目 DSN。替换为 sentry.io 控制台你的 iOS 项目 DSN。
    private static let dsn = "https://<<PUBLIC_KEY>>@o<<ORG>>.ingest.sentry.io/<<PROJECT_ID>>"
}
```

> 注：`SentrySDK.start` 不抛错，按项目「不过度防御」规范（`.claude/rules/swift-style.md` §5）不再包 try/catch。

- [ ] **Step 4: 跑测试确认通过**

Run: `xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 16' test -only-testing:NiannianTests/CrashReporterTests`
Expected: PASS（3 用例）。

- [ ] **Step 5: Commit**

```bash
git add Niannian/Core/CrashReporting/CrashReporter.swift NiannianTests/CrashReporterTests.swift
git commit -m "feat: 崩溃上报门面（幂等 + Sentry 最小化初始化）

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 4: ContentView 接 boot

**Files:**
- Modify: `Niannian/ContentView.swift`

- [ ] **Step 1: 加两个 AppStorage 标志**

在 `ContentView` 现有 `@AppStorage("guide.seen")` 下方加：

```swift
    @AppStorage("privacy.consented") private var privacyConsented: Bool = false
    @AppStorage("settings.crashReporting") private var crashReportingEnabled: Bool = true
```

- [ ] **Step 2: 在 body 末尾挂 task / onChange**

把 `body` 里 `.id(localization.language)` 之后追加两个修饰符：

```swift
        .id(localization.language)
        .task {
            CrashReporter.shared.bootIfAllowed(consented: privacyConsented, enabled: crashReportingEnabled)
        }
        .onChange(of: privacyConsented) { _, consented in
            CrashReporter.shared.bootIfAllowed(consented: consented, enabled: crashReportingEnabled)
        }
```

- [ ] **Step 3: 构建验证**

Run: `make build`
Expected: 构建成功，无报错。

- [ ] **Step 4: Commit**

```bash
git add Niannian/ContentView.swift
git commit -m "feat: ContentView 在同意后初始化崩溃上报

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 5: 新增 4 个 i18n key（8 语言）

**Files:**
- Modify: `Niannian/Resources/Localizable.xcstrings`

- [ ] **Step 1: 用脚本插入 key（避免手改 JSON 出错）**

在仓库根目录运行以下 Python（标准库，幂等：已存在的 key 跳过）：

```bash
python3 - <<'PY'
import json
p = "Niannian/Resources/Localizable.xcstrings"
d = json.load(open(p, encoding="utf-8"))
add = {
  "settings_section_diagnostics": {
    "zh-Hans":"诊断","zh-Hant":"診斷","en":"Diagnostics","ja":"診断","ko":"진단",
    "de":"Diagnose","es":"Diagnóstico","fr":"Diagnostic"
  },
  "settings_crash_reporting": {
    "zh-Hans":"发送崩溃诊断","zh-Hant":"傳送當機診斷","en":"Send crash diagnostics",
    "ja":"クラッシュ診断を送信","ko":"충돌 진단 전송","de":"Absturzdiagnose senden",
    "es":"Enviar diagnósticos de fallos","fr":"Envoyer les diagnostics de plantage"
  },
  "settings_crash_reporting_footer": {
    "zh-Hans":"仅上报匿名崩溃诊断，不含任何提醒内容，可随时关闭。",
    "zh-Hant":"僅上報匿名當機診斷，不含任何提醒內容，可隨時關閉。",
    "en":"Only anonymous crash diagnostics are sent — never your reminder content. Turn off anytime.",
    "ja":"匿名のクラッシュ診断のみを送信します。リマインダーの内容は一切含まれません。いつでもオフにできます。",
    "ko":"익명 충돌 진단만 전송하며 리마인더 내용은 절대 포함하지 않습니다. 언제든지 끌 수 있습니다.",
    "de":"Es werden nur anonyme Absturzdiagnosen gesendet – niemals deine Erinnerungsinhalte. Jederzeit deaktivierbar.",
    "es":"Solo se envían diagnósticos de fallos anónimos, nunca el contenido de tus recordatorios. Puedes desactivarlo cuando quieras.",
    "fr":"Seuls des diagnostics de plantage anonymes sont envoyés, jamais le contenu de vos rappels. Désactivable à tout moment."
  },
  "guide_privacy_consent": {
    "zh-Hans":"继续即代表你同意我们的隐私政策",
    "zh-Hant":"繼續即代表你同意我們的隱私政策",
    "en":"By continuing, you agree to our Privacy Policy",
    "ja":"続行すると、プライバシーポリシーに同意したものとみなされます",
    "ko":"계속하면 개인정보 처리방침에 동의하는 것으로 간주됩니다",
    "de":"Wenn du fortfährst, stimmst du unserer Datenschutzrichtlinie zu",
    "es":"Al continuar, aceptas nuestra Política de Privacidad",
    "fr":"En continuant, vous acceptez notre Politique de confidentialité"
  },
}
for key, locs in add.items():
    if key in d["strings"]:
        continue
    d["strings"][key] = {
        "extractionState": "manual",
        "localizations": {
            lc: {"stringUnit": {"state": "translated", "value": v}}
            for lc, v in locs.items()
        },
    }
json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
open(p, "a", encoding="utf-8").write("\n")
print("done")
PY
```

Expected: 打印 `done`。

- [ ] **Step 2: 验证 key 已写入**

Run: `python3 -c "import json;d=json.load(open('Niannian/Resources/Localizable.xcstrings'));print(all(k in d['strings'] for k in ['settings_section_diagnostics','settings_crash_reporting','settings_crash_reporting_footer','guide_privacy_consent']))"`
Expected: `True`

- [ ] **Step 3: 构建验证**

Run: `make build`
Expected: 构建成功（String Catalog 编译通过）。

- [ ] **Step 4: Commit**

```bash
git add Niannian/Resources/Localizable.xcstrings
git commit -m "i18n: 崩溃诊断开关与首启同意文案（8 语）

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 6: 设置页「诊断」section + 开关

**Files:**
- Modify: `Niannian/Features/Settings/SettingsView.swift`

- [ ] **Step 1: 加 AppStorage 绑定**

在 `SettingsView` 现有 `@AppStorage("settings.haptic")` 下方加：

```swift
    @AppStorage("settings.crashReporting") private var crashReportingEnabled: Bool = true
```

- [ ] **Step 2: 在备份 section 之后插入诊断 section**

在 `body` 里 `section(loc("settings_section_backup")) { ... }` 这一段之后、`section(loc("settings_section_brand"))` 之前插入：

```swift
                section(loc("settings_section_diagnostics")) {
                    toggleRow(icon: "ladybug",
                              title: loc("settings_crash_reporting"),
                              isOn: $crashReportingEnabled)
                    Text(loc("settings_crash_reporting_footer"))
                        .font(.system(size: 12))
                        .foregroundStyle(ColorTokens.textDisabled)
                        .padding(.horizontal, 28)
                        .padding(.top, 6)
                }
```

- [ ] **Step 3: 构建验证**

Run: `make build`
Expected: 构建成功。

- [ ] **Step 4: Commit**

```bash
git add Niannian/Features/Settings/SettingsView.swift
git commit -m "feat: 设置页崩溃诊断开关（默认开，可关）

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 7: Guide 末页隐私同意提示 + 置 consent

**Files:**
- Modify: `Niannian/Features/Guide/GuideView.swift`

- [ ] **Step 1: 加 AppStorage 与隐私政策 URL 常量**

在 `GuideView` 现有 `@AppStorage("settings.haptic")` 下方加：

```swift
    @AppStorage("privacy.consented") private var privacyConsented: Bool = false
```

在 `private let pageCount = 3` 下方加（部署 `landing/privacy.html` 后替换为真实公网 URL）：

```swift
    /// 隐私政策落地页公网地址，部署 landing/privacy.html 后替换。
    private static let privacyPolicyURL = URL(string: "https://<<DEPLOYED_PRIVACY_URL>>")!
```

- [ ] **Step 2: 在 cta 下方加同意提示**

在 `body` 的 `VStack` 里，`cta` 之后追加同意提示视图引用：

```swift
                pageIndicator
                cta
                privacyConsentCaption
```

并在 `cta` 计算属性之后新增：

```swift
    /// 首启隐私同意提示：可点开隐私政策。完成引导即视为同意（finishGuide 置位）。
    private var privacyConsentCaption: some View {
        Link(destination: Self.privacyPolicyURL) {
            Text(loc("guide_privacy_consent"))
                .font(.system(size: 12))
                .foregroundStyle(ColorTokens.textDisabled)
                .underline()
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 32)
    }
```

- [ ] **Step 3: finishGuide 里置 consent**

把 `finishGuide()` 改为同时置同意标志：

```swift
    private func finishGuide() {
        if hapticEnabled { Haptic.fire(.success) }
        withAnimation(.easeInOut(duration: 0.35)) {
            privacyConsented = true
            guideSeen = true
        }
    }
```

- [ ] **Step 4: 构建验证**

Run: `make build`
Expected: 构建成功。

- [ ] **Step 5: Commit**

```bash
git add Niannian/Features/Guide/GuideView.swift
git commit -m "feat: 首启隐私同意门（Guide 末页同意提示 + 置 consent）

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 8: PrivacyInfo.xcprivacy 申报 Crash Data

**Files:**
- Modify: `Niannian/Resources/PrivacyInfo.xcprivacy:7-8`

- [ ] **Step 1: 把空的 NSPrivacyCollectedDataTypes 填上崩溃/诊断数据**

将：

```xml
    <key>NSPrivacyCollectedDataTypes</key>
    <array/>
```

替换为：

```xml
    <key>NSPrivacyCollectedDataTypes</key>
    <array>
        <dict>
            <key>NSPrivacyCollectedDataType</key>
            <string>NSPrivacyCollectedDataTypeCrashData</string>
            <key>NSPrivacyCollectedDataTypeLinked</key>
            <false/>
            <key>NSPrivacyCollectedDataTypeTracking</key>
            <false/>
            <key>NSPrivacyCollectedDataTypePurposes</key>
            <array>
                <string>NSPrivacyCollectedDataTypePurposeAppFunctionality</string>
            </array>
        </dict>
        <dict>
            <key>NSPrivacyCollectedDataType</key>
            <string>NSPrivacyCollectedDataTypeOtherDiagnosticData</string>
            <key>NSPrivacyCollectedDataTypeLinked</key>
            <false/>
            <key>NSPrivacyCollectedDataTypeTracking</key>
            <false/>
            <key>NSPrivacyCollectedDataTypePurposes</key>
            <array>
                <string>NSPrivacyCollectedDataTypePurposeAppFunctionality</string>
            </array>
        </dict>
    </array>
```

- [ ] **Step 2: 校验 plist 合法**

Run: `plutil -lint Niannian/Resources/PrivacyInfo.xcprivacy`
Expected: `OK`

- [ ] **Step 3: Commit**

```bash
git add Niannian/Resources/PrivacyInfo.xcprivacy
git commit -m "compliance: 隐私清单申报 Crash Data / 诊断数据（Not Linked）

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 9: dSYM 上传脚本

**Files:**
- Create: `scripts/upload_dsyms.sh`

- [ ] **Step 1: 写脚本**

`scripts/upload_dsyms.sh`：

```bash
#!/usr/bin/env bash
# 上传 dSYM 到 Sentry 以符号化崩溃栈。
# 前置：brew install getsentry/tools/sentry-cli
# 环境变量：SENTRY_ORG / SENTRY_PROJECT / SENTRY_AUTH_TOKEN
# 用法：scripts/upload_dsyms.sh <path-to-.xcarchive 或 dSYMs 目录>
set -euo pipefail

DSYM_PATH="${1:-}"
if [[ -z "$DSYM_PATH" ]]; then
  echo "用法: $0 <path-to-.xcarchive 或 dSYMs 目录>" >&2
  exit 1
fi
: "${SENTRY_ORG:?需设置 SENTRY_ORG}"
: "${SENTRY_PROJECT:?需设置 SENTRY_PROJECT}"
: "${SENTRY_AUTH_TOKEN:?需设置 SENTRY_AUTH_TOKEN}"

sentry-cli debug-files upload --include-sources \
  -o "$SENTRY_ORG" -p "$SENTRY_PROJECT" "$DSYM_PATH"
```

- [ ] **Step 2: 加执行权限并校验语法**

Run: `chmod +x scripts/upload_dsyms.sh && bash -n scripts/upload_dsyms.sh && echo OK`
Expected: `OK`

- [ ] **Step 3: Commit**

```bash
git add scripts/upload_dsyms.sh
git commit -m "chore: dSYM 上传脚本（sentry-cli）

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 10: 合规文档同步

**Files:**
- Modify: `landing/privacy.html`
- Modify: `AppStoreMetadata/SUBMISSION_CHECKLIST.md:39`
- Modify: `CLAUDE.md`

- [ ] **Step 1: 隐私政策落地页加崩溃诊断条款**

先 `Read landing/privacy.html` 看现有 section 结构（标题标签、段落标签、中英双语处理方式），照同样 markup 新增一节，内容（双语）：

- 标题：崩溃诊断 / Crash Diagnostics
- 正文（中）：为定位并修复崩溃，App 在你同意后通过 Sentry 收集匿名崩溃诊断（操作系统版本、设备型号、App 版本、崩溃调用栈）。**不收集你的提醒内容、不收集可识别你身份的信息、不用于追踪。** 你可随时在「设置 → 诊断」关闭。
- 正文（英）：To diagnose and fix crashes, with your consent the app collects anonymous crash diagnostics (OS version, device model, app version, crash stack trace) via Sentry. **It never collects your reminder content, no personally identifiable information, and is not used for tracking.** You can turn it off anytime under Settings → Diagnostics.
- 第三方 SDK 目录：Sentry（Functional Software, Inc.）—— 用途：崩溃诊断；数据：崩溃日志、设备/OS/App 版本；官网/隐私政策链接 https://sentry.io/privacy/

- [ ] **Step 2: 改提审清单隐私问卷说明**

`AppStoreMetadata/SUBMISSION_CHECKLIST.md` 第 39 行：

将：

```
- App 隐私问卷：全选 **Data Not Collected**（纯本地存储，不收集任何数据）
```

替换为：

```
- App 隐私问卷：除「崩溃诊断」外其余全选 **Data Not Collected**。**Crash Data + Other Diagnostic Data** 申报为 **Not Linked to identity、Not used for tracking、用途 App Functionality**，数据处理方 Functional Software（Sentry）。崩溃上报默认开、设置可关、首启同意后才启用。
```

- [ ] **Step 3: 改 CLAUDE.md 隐私定位表述**

`CLAUDE.md` 末尾「资源与上架」节，将：

```
- App Privacy 必须全选 `Data Not Collected`（纯本地存储，不收集任何东西）。
```

替换为：

```
- App Privacy：除崩溃诊断外全选 `Data Not Collected`。崩溃上报经 Sentry（单 SDK，`Core/CrashReporting/`），申报 `Crash Data` + `Other Diagnostic Data`（Not Linked、不用于 tracking），默认开、设置「诊断」可关、首启 Guide 同意后才初始化。**绝不上报提醒内容**（`sendDefaultPii=false`、无面包屑）。详见 `docs/superpowers/specs/2026-05-31-crash-reporting-integration-design.md`。
```

- [ ] **Step 4: Commit**

```bash
git add landing/privacy.html AppStoreMetadata/SUBMISSION_CHECKLIST.md CLAUDE.md
git commit -m "compliance: 隐私政策/提审清单/CLAUDE.md 同步崩溃诊断披露

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

## Task 11: 全量回归 + 收尾验证

- [ ] **Step 1: 跑全部测试**

Run: `xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 16' test`
Expected: 全绿，含 `CrashReporterGateTests`、`CrashReporterTests`。

- [ ] **Step 2: 确认无硬编码 DSN/URL 占位漏填检查**

Run: `grep -rn "<<PUBLIC_KEY>>\|<<DEPLOYED_PRIVACY_URL>>" Niannian`
Expected: 列出 `CrashReporter.swift` 的 DSN 与 `GuideView.swift` 的隐私 URL 两处占位——上线前必须替换为真实值（建 Sentry 项目拿 DSN、部署 privacy.html 拿 URL）。这是**已知待填项**，非代码缺陷。

- [ ] **Step 3: 人工冒烟**

模拟器跑 App：① 首启走完 Guide（看到隐私同意提示、可点开链接）→ ② 进设置「诊断」看到开关默认开、footer 文案正确、可关 → ③ 关掉重启 App 不应初始化 Sentry。

---

## Self-Review 记录

- Spec §2 架构 → Task 2/3；§3 数据流/时机 → Task 4/6/7；§4 数据最小化 → Task 3 `defaultStart`；§5 错误处理 → Task 3 注（按规范不过度防御）；§6 dSYM → Task 9；§7 合规 → Task 8/10；§8 i18n → Task 5；§9 测试 → Task 2/3/11；§10 YAGNI → 全程未引入路由/Bugly/CocoaPods。无遗漏。
- 类型一致：`CrashReporterGate.shouldBoot(consented:enabled:)`、`CrashReporter.bootIfAllowed(consented:enabled:)`、`init(startSentry:)`、AppStorage key `privacy.consented` / `settings.crashReporting` 全计划统一。
- 占位：DSN 与隐私 URL 为**有意保留**的人工待填项，Task 11 Step 2 显式检查，非计划缺陷。
