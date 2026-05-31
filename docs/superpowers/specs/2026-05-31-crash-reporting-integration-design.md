# 崩溃日志收集集成设计（念念 Niannian）

> 日期：2026-05-31 · 状态：待实现 · 关联：本设计破坏原「纯本地、Data Not Collected」隐私定位，须同步改隐私申报与文档。

## 1. 背景与目标

念念上线后需要拿到线上崩溃日志才能定位修复。约束：

- 工程是 XcodeGen + SPM、刻意不用 CocoaPods（见 `CLAUDE.md` 项目生成机制）。
- 现有隐私定位为「纯本地、不收集任何数据、ASC 隐私问卷全选 Data Not Collected」。接崩溃 SDK 后该定位必须调整并合规披露。

**选型决策（已与用户确认）**：只接**单一 Sentry**，不做国内 Bugly、不做区域路由。理由：崩溃在代码里，国内外跑同一份二进制，海外用户会触发同样崩溃并经 Sentry 上报，样本有代表性；单 SDK 大幅降复杂度（仅 SwiftPM、单数据处理方、单 dSYM 上传）。已知欠采样：纯国内场景触发的崩溃（如农历闰月边界）若国内用户上报链路不通会欠采，靠海外中文 locale 用户兜底，接受此误差。

**成功标准**：

1. 线上崩溃经 Sentry 可见、可符号化定位。
2. 绝不上报任何用户提醒内容（标题/备注/日期）。
3. 默认开启上报，设置页可关；首启须先同意隐私政策才初始化 SDK。
4. 上报开关 / 同意门的 boot 门控逻辑有单元测试覆盖。
5. 隐私申报（ASC 问卷、`PrivacyInfo.xcprivacy`、隐私政策落地页、`CLAUDE.md`、提审清单）全部同步更新。

## 2. 架构与组件

新增模块 `Niannian/Core/CrashReporting/`，对外只暴露一个门面单例：

```
Core/CrashReporting/
├── CrashReporter.swift         // 门面单例：bootIfAllowed() 幂等，门控 + 初始化 Sentry
└── CrashReporterGate.swift     // 纯函数 shouldBoot(consented:enabled:) -> Bool，可单测
```

- `CrashReporter.shared.bootIfAllowed()`：读 `privacy.consented`（首启同意）与 `settings.crashReporting`（开关），经 `CrashReporterGate.shouldBoot(...)` 判断，为真才初始化 Sentry。**幂等**：内部 `private var started = false`，已启动直接返回。
- 门控判断抽成纯函数，便于单测，不依赖真实 SDK / AppStorage。

### 依赖接入（Sentry，SwiftPM）

`project.yml`：

```yaml
packages:
  Sentry:
    url: https://github.com/getsentry/sentry-cocoa
    from: 8.0.0
# target Niannian dependencies 追加：
    - package: Sentry
      product: Sentry
```

Sentry 官方支持 SwiftPM 且自带 `PrivacyInfo.xcprivacy`，无需 vendoring、无 bridging header、不引 CocoaPods。

## 3. 数据流与初始化时机

```
App 启动
  → ContentView .task { CrashReporter.shared.bootIfAllowed() }   // init() 太早且首启未同意，放这里
首启 Guide 流程
  → 末页「开始」按钮含「继续即代表同意《隐私政策》」可点链接
  → finishGuide() 同时置 guide.seen = true 与 privacy.consented = true
  → onChange(privacy.consented) 再次 bootIfAllowed()（幂等）
设置页「发送崩溃诊断」开关
  → 关：置 settings.crashReporting=false，下次启动不再 boot（本次运行不强制热停用，见 §9）
  → 开：置 true，下次启动 boot
崩溃发生 → Sentry 本地捕获 → 下次启动上报
```

- boot 放 `ContentView.task`（`NiannianApp.init()` 过早、且首启尚未同意，不在此初始化）。
- 同意门：复用首启 Guide。末页 CTA 旁加一行隐私政策同意提示 + 链接（新 i18n key）。`finishGuide()` 里置 `privacy.consented = true`。该同意门为 GDPR/PIPL 合规要求，非可选复杂度。
- 开关：设置页新增「崩溃诊断」section + `toggleRow`，绑定 `@AppStorage("settings.crashReporting")` 默认 `true`。

### 设计原则：透明 / 隐私优先（硬约束）

让用户知情是第一位的，不藏不默默采集：

- 首启同意提示**显式可见**，不埋进折叠条款；隐私政策链接可点开。
- 设置开关下方 footer 用人话说清：**仅上报匿名崩溃诊断，绝不含任何提醒内容**，可随时关闭。
- 隐私政策落地页明列第三方 SDK（Sentry）、采集的数据类型与用途。
- 与 App「纯本地、克制」气质一致：能不采的绝不采，只取定位崩溃必需的最小元数据。

## 4. 数据最小化红线（硬约束，写进实现）

- **绝不上报用户提醒内容**：标题、备注、日期一律不进崩溃栈附加信息 / 面包屑 / 自定义日志。
- 关 PII：`options.sendDefaultPii = false`；不设 user email/id；Sentry 后台开启「不存储 IP」。
- 只发标准崩溃元数据：OS 版本、机型、App 版本、调用栈、线程状态。

## 5. 错误处理

- `bootIfAllowed()` 内初始化包一层防御（外部 SDK 边界，少数该防御处）：SDK 初始化抛错绝不拖垮 App；release 不静默到无感，debug 下 `print` 出来。

## 6. dSYM 符号化（运营）

- 每个发布版本 dSYM 用 `sentry-cli` 上传 Sentry。
- 新增 `scripts/upload_dsyms.sh`（幂等，读 archive 路径），archive 后手动跑或挂 Run Script build phase。
- 归档保存每个上架版本的 dSYM（版本号/构建号对不上则符号化失败）。

## 7. 隐私申报 / 合规改动（不可省）

| 位置 | 改动 |
|---|---|
| `Niannian/Resources/PrivacyInfo.xcprivacy` | 申报 Crash Data / Diagnostic Data（Not Linked、不用于 tracking） |
| ASC 隐私问卷 | 从「全选 Data Not Collected」改为申报 Crash Data，数据处理方列 Functional Software/Sentry |
| `landing/privacy.html` | 加崩溃诊断条款 + 第三方 SDK 目录（列 Sentry） |
| `AppStoreMetadata/SUBMISSION_CHECKLIST.md:39` | 改「全选 Data Not Collected」那句 |
| `CLAUDE.md` | 改「App Privacy 必须全选 Data Not Collected」「不收集任何东西」相关表述 |

## 8. i18n（新 String Catalog key，禁止硬编码）

`Niannian/Resources/Localizable.xcstrings` 新增（snake_case）：

- `settings_section_diagnostics` / `settings_crash_reporting`（设置开关标题）
- `guide_privacy_consent`（首启「继续即代表同意隐私政策」）+ `guide_privacy_link`（「隐私政策」链接文案）
- 必要时 `settings_crash_reporting_footer`（开关下方说明：仅上报匿名崩溃诊断，不含提醒内容）

中英文（6 语）均补齐。

## 9. 测试

- `CrashReporterGateTests`：注入 consented / enabled 组合，断言 `shouldBoot(...)` 真值表（沿用项目「依赖注入、固定环境」模式）。
- `bootIfAllowed()` 幂等性：连续调用只 start 一次（用 spy / 可注入初始化闭包验证，不触真实 SDK）。
- SDK 实际上报不可单测，逻辑全部收进纯函数门控 + 门面，SDK 包装层做薄。

## 10. 不做（YAGNI）

- 不做国内 Bugly、不做区域路由、不引 CocoaPods、不引 Firebase。
- 不做自定义面包屑/性能监控/ANR 采集（只要崩溃）。
- 不做用户身份关联、分群、自定义维度。
- 不做即时 SDK 热停用（关开关下次启动生效即可）。

## 11. 风险清单

1. Sentry SaaS（sentry.io）在国内上报链路不稳/不通，国内崩溃欠采样 —— 已知并接受，靠海外用户兜底。
2. Storefront/网络位置不影响初始化（无区域路由），但 PIPL 跨境数据：国内用户崩溃数据经海外 Sentry 处理属跨境传输，靠首启同意门 + 隐私政策披露兜合规。
3. 隐私定位反转是产品决策，需确认愿意承担 ASC 问卷改判 + 第三方 SDK 披露义务。
