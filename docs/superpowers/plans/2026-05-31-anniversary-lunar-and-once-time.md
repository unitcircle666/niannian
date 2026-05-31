# 农历显示 / 一次性时间 / 过期态 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 让农历纪念日显示真正的本地化农历日期（zh+ko，双历），删掉全局「显示农历」开关，一次性任务默认时间改为当前+1h 并拦截过去时间，过期一次性任务独立「已过期」分组置顶。

**Architecture:** 纯逻辑（农历格式化、语言判定、分组）走可单测的 struct/static 方法并 TDD；视图层（AnniversaryRow / ComposeSheet / HomeView / ReminderRow）做薄改动，用编译 + 模拟器目视验证（本仓库测试只覆盖逻辑层，不写视图测试，遵循既有约定）。农历计算沿用 Foundation `Calendar(.chinese)`，显示串用确定性手工映射（不依赖 DateFormatter 历法输出、不引第三方库）。过期是由 `dueDate` 与「现在」实时推导的派生状态，**不落库**（`Reminder` 不加字段，遵守「完成即销毁」）。

**Tech Stack:** SwiftUI / SwiftData (iOS 17 `@Observable`)、XCTest、XcodeGen、String Catalog（`Localizable.xcstrings`）。

---

## 公共约定

**测试 / 构建命令**（每个任务的 run 步骤引用）：

```bash
# 新增 / 删除源码或测试文件后，必须先重新生成工程（.xcodeproj 是 git-ignored）：
make generate

# 跑单个测试类（需 iOS Simulator runtime；机器若无 runtime 用 make test-build 仅验证编译）：
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:NiannianTests/<TestClass>

# 视图改动 / 全量编译验证：
make build && make test-build
```

> 注：仅**新增或删除文件**时需要 `make generate`；只改已有文件不需要。每个任务的步骤会显式标注。

## 文件结构（创建 / 修改一览）

- 创建 `Niannian/Core/LunarCalendar/LunarFormatter.swift` —— 农历 `LunarDate` → 本地化串（zh/ko），其余语言返回 nil。
- 创建 `NiannianTests/LunarFormatterTests.swift` —— LunarFormatter 单测。
- 创建 `NiannianTests/AppLanguageTests.swift` —— `lunarStyle` / `usesLunar` 单测。
- 修改 `Niannian/Core/Localization/AppLanguage.swift` —— 加 `LunarStyle` 枚举 + `lunarStyle(_:)` / `usesLunar(_:)`。
- 修改 `Niannian/Features/Home/AnniversaryRow.swift` —— `dateLabel` 农历双历显示。
- 修改 `Niannian/Core/Settings/AppSettings.swift` —— 删 `showLunarKey`。
- 修改 `Niannian/Features/Settings/SettingsView.swift` —— 删「显示农历」分组、`showLunar`、`shouldShowLunarSection`。
- 修改 `Niannian/Features/Compose/ComposeSheet.swift` —— 门控改 `usesLunar`、删 `showLunar`、加时间错误内联提示。
- 修改 `Niannian/Features/Compose/ComposeViewModel.swift` —— 默认 +1h、保存校验 `pastTime`、去静默夹紧、存 `now` 闭包。
- 修改 `NiannianTests/ComposeViewModelTests.swift` —— 修正受新校验影响的旧用例 + 加新用例。
- 修改 `Niannian/Features/Home/HomeSection.swift` —— 加 `.expired`。
- 修改 `Niannian/Features/Home/HomeViewModel.swift` —— `group` 过期分支。
- 修改 `Niannian/Features/Home/HomeView.swift` —— 过期分组标题红 + 传 `isExpired`。
- 修改 `Niannian/Features/Home/ReminderRow.swift` —— 加 `isExpired`，时间标红。
- 修改 `NiannianTests/HomeViewModelTests.swift` —— 过期分组用例。
- 修改 `Niannian/Resources/Localizable.xcstrings` —— 增 `home_section_expired` / `compose_time_past`，删 `settings_show_lunar` / `settings_section_lunar`。

---

### Task 1: AppLanguage 农历风格判定

**Files:**
- Modify: `Niannian/Core/Localization/AppLanguage.swift`
- Test: `NiannianTests/AppLanguageTests.swift`（创建）

- [ ] **Step 1: 写失败测试**

创建 `NiannianTests/AppLanguageTests.swift`：

```swift
import XCTest
@testable import Niannian

/// AppLanguage 农历风格判定：决定哪些语言显示农历、用哪种写法。
final class AppLanguageTests: XCTestCase {
    func test_lunarStyle_chinese_isZh() {
        XCTAssertEqual(AppLanguage.lunarStyle(.zhHans), .zh)
        XCTAssertEqual(AppLanguage.lunarStyle(.zhHant), .zh)
    }

    func test_lunarStyle_korean_isKo() {
        XCTAssertEqual(AppLanguage.lunarStyle(.ko), .ko)
    }

    func test_lunarStyle_western_isNil() {
        XCTAssertNil(AppLanguage.lunarStyle(.en))
        XCTAssertNil(AppLanguage.lunarStyle(.ja))
        XCTAssertNil(AppLanguage.lunarStyle(.de))
        XCTAssertNil(AppLanguage.lunarStyle(.fr))
        XCTAssertNil(AppLanguage.lunarStyle(.es))
    }

    func test_lunarStyle_system_followsPreferred() {
        XCTAssertEqual(AppLanguage.lunarStyle(.system, systemPreferred: ["zh-Hans", "en"]), .zh)
        XCTAssertEqual(AppLanguage.lunarStyle(.system, systemPreferred: ["ko-KR"]), .ko)
        XCTAssertNil(AppLanguage.lunarStyle(.system, systemPreferred: ["en-US"]))
        XCTAssertNil(AppLanguage.lunarStyle(.system, systemPreferred: []))
    }

    func test_usesLunar_matchesStyle() {
        XCTAssertTrue(AppLanguage.usesLunar(.zhHant))
        XCTAssertTrue(AppLanguage.usesLunar(.ko))
        XCTAssertFalse(AppLanguage.usesLunar(.fr))
        XCTAssertFalse(AppLanguage.usesLunar(.ja))
    }
}
```

- [ ] **Step 2: `make generate` 纳入新测试文件，运行确认失败**

```bash
make generate
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:NiannianTests/AppLanguageTests
```
Expected: 编译失败（`lunarStyle` / `usesLunar` / `LunarStyle` 未定义）。

- [ ] **Step 3: 实现**

在 `Niannian/Core/Localization/AppLanguage.swift` 末尾、`isChinese(_:)` 之后追加（仍在 `AppLanguage` 内）：

```swift
    /// 农历显示风格。决定是否显示农历及其写法（中文 / 韩语）。
    enum LunarStyle: Equatable { case zh, ko }

    /// 当前语言的农历风格：中文系→.zh、韩语→.ko、其余 nil（不显示农历）。
    /// 日本已废农历、西语无农历文化，均返回 nil。`.system` 看系统首选语言前缀。
    static func lunarStyle(
        _ language: AppLanguage,
        systemPreferred: [String] = Locale.preferredLanguages
    ) -> LunarStyle? {
        switch language {
        case .zhHans, .zhHant: return .zh
        case .ko: return .ko
        case .system:
            guard let first = systemPreferred.first else { return nil }
            if first.hasPrefix("zh") { return .zh }
            if first.hasPrefix("ko") { return .ko }
            return nil
        default: return nil
        }
    }

    /// 是否显示农历（= 有农历风格）。供 compose 门控、设置等使用。
    static func usesLunar(
        _ language: AppLanguage,
        systemPreferred: [String] = Locale.preferredLanguages
    ) -> Bool {
        lunarStyle(language, systemPreferred: systemPreferred) != nil
    }
```

- [ ] **Step 4: 运行确认通过**

```bash
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:NiannianTests/AppLanguageTests
```
Expected: PASS（6 个用例）。

- [ ] **Step 5: 提交**

```bash
git add Niannian/Core/Localization/AppLanguage.swift NiannianTests/AppLanguageTests.swift project.yml
git commit -m "feat: AppLanguage 农历风格判定 lunarStyle/usesLunar（zh+ko）"
```

> 注：`project.yml` 通常不变；若 `make generate` 改了它则一并提交。下同。

---

### Task 2: LunarFormatter 本地化农历串

**Files:**
- Create: `Niannian/Core/LunarCalendar/LunarFormatter.swift`
- Test: `NiannianTests/LunarFormatterTests.swift`（创建）

- [ ] **Step 1: 写失败测试**

创建 `NiannianTests/LunarFormatterTests.swift`：

```swift
import XCTest
@testable import Niannian

/// LunarFormatter：农历日期 → 本地化串。确定性手工映射，钉死各语言输出。
final class LunarFormatterTests: XCTestCase {
    let f = LunarFormatter()

    func test_zh_basicDate() {
        let l = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: false)
        XCTAssertEqual(f.string(for: l, language: .zhHans), "六月初四")
        XCTAssertEqual(f.string(for: l, language: .zhHant), "六月初四")
    }

    func test_zh_leapMonth_prefixed() {
        let l = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: true)
        XCTAssertEqual(f.string(for: l, language: .zhHans), "闰六月初四")
    }

    func test_zh_dayBoundaries() {
        func day(_ d: Int) -> String? {
            f.string(for: LunarDate(year: 2025, month: 1, day: d, isLeapMonth: false), language: .zhHans)
        }
        XCTAssertEqual(day(1),  "正月初一")
        XCTAssertEqual(day(9),  "正月初九")
        XCTAssertEqual(day(10), "正月初十")
        XCTAssertEqual(day(11), "正月十一")
        XCTAssertEqual(day(19), "正月十九")
        XCTAssertEqual(day(20), "正月二十")
        XCTAssertEqual(day(21), "正月廿一")
        XCTAssertEqual(day(29), "正月廿九")
        XCTAssertEqual(day(30), "正月三十")
    }

    func test_zh_monthBoundaries() {
        func month(_ m: Int) -> String? {
            f.string(for: LunarDate(year: 2025, month: m, day: 1, isLeapMonth: false), language: .zhHans)
        }
        XCTAssertEqual(month(1),  "正月初一")
        XCTAssertEqual(month(10), "十月初一")
        XCTAssertEqual(month(11), "冬月初一")
        XCTAssertEqual(month(12), "腊月初一")
    }

    func test_ko_basicAndLeap() {
        let l = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: false)
        XCTAssertEqual(f.string(for: l, language: .ko), "음력 6월 4일")
        let leap = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: true)
        XCTAssertEqual(f.string(for: leap, language: .ko), "음력 윤6월 4일")
    }

    func test_unsupportedLanguage_returnsNil() {
        let l = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: false)
        XCTAssertNil(f.string(for: l, language: .en))
        XCTAssertNil(f.string(for: l, language: .ja))
        XCTAssertNil(f.string(for: l, language: .fr))
    }
}
```

- [ ] **Step 2: `make generate` 后运行确认失败**

```bash
make generate
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:NiannianTests/LunarFormatterTests
```
Expected: 编译失败（`LunarFormatter` 未定义）。

- [ ] **Step 3: 实现**

创建 `Niannian/Core/LunarCalendar/LunarFormatter.swift`：

```swift
import Foundation

/// 把农历日期格式化为当前语言的显示串。仅中文（zh-Hans/zh-Hant）与韩语（ko）有意义，
/// 其余语言返回 nil（调用方回退公历显示）。
/// 用确定性手工映射而非 DateFormatter，保证各语言输出可被单测钉死、不受系统历法格式化差异影响。
struct LunarFormatter {

    /// 农历月名（index 0 = 正月 … 11 = 腊月）。
    private static let zhMonths = ["正月", "二月", "三月", "四月", "五月", "六月",
                                   "七月", "八月", "九月", "十月", "冬月", "腊月"]
    /// 中文数字 1..10（index 0 占位）。
    private static let zhNum = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]

    /// 将农历日期格式化为当前语言的显示串；不支持的语言返回 nil。
    func string(for lunar: LunarDate, language: AppLanguage) -> String? {
        switch AppLanguage.lunarStyle(language) {
        case .zh: return zhString(lunar)
        case .ko: return koString(lunar)
        case nil: return nil
        }
    }

    /// 中文写法：闰? + 月名 + 日（六月初四 / 闰六月初四）。月份由 Calendar(.chinese) 保证 1...12。
    private func zhString(_ l: LunarDate) -> String {
        let leap = l.isLeapMonth ? "闰" : ""
        return leap + Self.zhMonths[l.month - 1] + zhDay(l.day)
    }

    /// 中文日写法：初一..初十 / 十一..十九 / 二十 / 廿一..廿九 / 三十。
    private func zhDay(_ d: Int) -> String {
        switch d {
        case 1...10:  return "初" + Self.zhNum[d]
        case 11...19: return "十" + Self.zhNum[d - 10]
        case 20:      return "二十"
        case 21...29: return "廿" + Self.zhNum[d - 20]
        case 30:      return "三十"
        default:      return "\(d)"
        }
    }

    /// 韩语写法：음력 [윤]M월 d일。
    private func koString(_ l: LunarDate) -> String {
        let leap = l.isLeapMonth ? "윤" : ""
        return "음력 \(leap)\(l.month)월 \(l.day)일"
    }
}
```

- [ ] **Step 4: 运行确认通过**

```bash
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:NiannianTests/LunarFormatterTests
```
Expected: PASS（6 个用例）。

- [ ] **Step 5: 提交**

```bash
git add Niannian/Core/LunarCalendar/LunarFormatter.swift NiannianTests/LunarFormatterTests.swift project.yml
git commit -m "feat: LunarFormatter 本地化农历串（中文六月初四 / 韩语 음력 6월 4일）"
```

---

### Task 3: AnniversaryRow 农历双历显示

**Files:**
- Modify: `Niannian/Features/Home/AnniversaryRow.swift:88-94`（`dateLabel`）

- [ ] **Step 1: 改 `dateLabel`**

把 `AnniversaryRow.swift` 的 `dateLabel` 计算属性整体替换为：

```swift
    /// 下一次发生的日期文案。
    /// 公历项：本地化公历日（MMMMd）。
    /// 农历项（zh/ko）：「农历串 · 公历落点」，如「六月初四 · 7月8日」。
    /// 农历项在非 zh/ko 语言下（历史 / 导入数据）：回退只显公历落点。
    private var dateLabel: String {
        let f = DateFormatter()
        f.locale = LocalizationManager.shared.locale
        f.setLocalizedDateFormatFromTemplate("MMMMd")
        let gregorian = f.string(from: nextOccurrence)
        guard reminder.calendarKind == .lunar else { return gregorian }
        let lunar = LunarConverter().toLunar(nextOccurrence)
        guard let lunarStr = LunarFormatter().string(for: lunar,
                                                      language: LocalizationManager.shared.language) else {
            return gregorian
        }
        return "\(lunarStr) · \(gregorian)"
    }
```

> 行内已有的「农历」胶囊（`if reminder.calendarKind == .lunar { Text(loc("compose_label_lunar")) … }`，行 30-36）保持不变，最终呈现：`[农历] 六月初四 · 7月8日`。

- [ ] **Step 2: 编译验证**

```bash
make build
```
Expected: BUILD SUCCEEDED（无需 `make generate`，未增删文件）。

- [ ] **Step 3: 目视验证（模拟器或原型）**

- 中文环境：农历纪念日行显示「农历 六月初四 · 7月8日」；公历纪念日仅显示公历日。
- 切到 English：同一条农历纪念日行回退为只显公历日（如 `Jul 8`）。
- 参照原型 `docs/mockup.html` 主页② / 纪念日列表⑩ 的目标样式。

- [ ] **Step 4: 提交**

```bash
git add Niannian/Features/Home/AnniversaryRow.swift
git commit -m "feat: 纪念日农历双历显示（农历串 + 公历落点，非 zh/ko 回退公历）"
```

---

### Task 4: 删除全局「显示农历」开关

**Files:**
- Modify: `Niannian/Core/Settings/AppSettings.swift:7`
- Modify: `Niannian/Features/Settings/SettingsView.swift`
- Modify: `Niannian/Features/Compose/ComposeSheet.swift:12,31-34,53`
- Modify: `Niannian/Resources/Localizable.xcstrings`（删 2 个 key）

- [ ] **Step 1: 删 `AppSettings.showLunarKey`**

`AppSettings.swift` 删除这一行：

```swift
    static let showLunarKey          = "settings.showLunar"
```

- [ ] **Step 2: `SettingsView` 删农历分组与相关成员**

删除 `@AppStorage` 行：

```swift
    @AppStorage("settings.showLunar") private var showLunar: Bool = true
```

删除整个农历分组块：

```swift
                if shouldShowLunarSection {
                    section(loc("settings_section_lunar")) {
                        toggleRow(icon: "moon.stars", title: loc("settings_show_lunar"), isOn: $showLunar)
                    }
                }
```

删除已无用的计算属性：

```swift
    /// 农历相关设置仅在中文环境显示，跟随当前应用内选定语言。
    private var shouldShowLunarSection: Bool {
        AppLanguage.isChinese(localization.language)
    }
```

> `localization`（`@State private var localization = LocalizationManager.shared`）仍被语言行 `localization.language.displayName` 使用，**保留**。

- [ ] **Step 3: `ComposeSheet` 门控改 `usesLunar`、删 `showLunar`**

删除 `@AppStorage` 行：

```swift
    @AppStorage(AppSettings.showLunarKey) private var showLunar: Bool = true
```

把 `showsCalendarChoice` 改为：

```swift
    /// 是否显示公历/农历选择：仅农历文化语言（中文 zh-Hans/zh-Hant + 韩语 ko）。
    private var showsCalendarChoice: Bool {
        AppLanguage.usesLunar(localization.language)
    }
```

把 body 里这行注释（行 53）更新（去掉「显示农历」措辞）：

```swift
                            // 农历仅农历文化语言（中文 / 韩语）使用：其余语言统一公历，不显示此选择。
                            if showsCalendarChoice { calendarSwitch }
```

- [ ] **Step 4: 删 i18n key `settings_show_lunar` / `settings_section_lunar`**

运行（确定性删除 JSON 两个 key）：

```bash
python3 - <<'PY'
import json
p = "Niannian/Resources/Localizable.xcstrings"
d = json.load(open(p, encoding="utf-8"))
for k in ["settings_show_lunar", "settings_section_lunar"]:
    d["strings"].pop(k, None)
json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print("removed; total keys:", len(d["strings"]))
PY
```
Expected: 输出 `removed; total keys: 124`。

- [ ] **Step 5: 编译验证**

```bash
make build && make test-build
```
Expected: BUILD SUCCEEDED（确认无残留引用 `showLunar` / `showLunarKey` / 两个 loc key）。

- [ ] **Step 6: 提交**

```bash
git add Niannian/Core/Settings/AppSettings.swift Niannian/Features/Settings/SettingsView.swift \
        Niannian/Features/Compose/ComposeSheet.swift Niannian/Resources/Localizable.xcstrings
git commit -m "feat: 删全局「显示农历」开关，compose 农历门控改 zh+ko"
```

---

### Task 5: ComposeViewModel 默认 +1h + 过去时间校验

**Files:**
- Modify: `Niannian/Features/Compose/ComposeViewModel.swift`
- Test: `NiannianTests/ComposeViewModelTests.swift`

- [ ] **Step 1: 改既有受影响测试 + 加新测试（先让新测试失败）**

在 `ComposeViewModelTests.swift` 中：

(a) 把 3 个 once 用例里的 `vm.dueDate = Date()` 改成未来时间（避免新校验把「设值到 save 之间流逝的时间」误判为过去）：

```swift
    /// 有效一次性任务保存落库。
    func test_save_validOnce_persists() throws {
        vm.title = "买礼物"
        vm.type = .once
        vm.dueDate = Date().addingTimeInterval(3600)
        try vm.save()
        XCTAssertEqual(try repo.all().count, 1)
        XCTAssertEqual(try repo.all().first?.title, "买礼物")
    }

    /// 超出30字的标题截断到30。
    func test_save_titleOver30Chars_truncatesTo30() throws {
        vm.title = String(repeating: "a", count: 50)
        vm.type = .once
        vm.dueDate = Date().addingTimeInterval(3600)
        try vm.save()
        XCTAssertEqual(try repo.all().first?.title.count, 30)
    }

    /// once 类型强制 category=other（即便 UI 设过）。
    func test_save_once_forcesCategoryOther() throws {
        vm.title = "X"
        vm.type = .once
        vm.category = .wedding
        vm.dueDate = Date().addingTimeInterval(3600)
        try vm.save()
        XCTAssertEqual(try repo.all().first?.category, .other)
    }
```

(b) 追加新用例：

```swift
    /// 新建态默认时间为「当前 + 1 小时」。
    func test_newOnce_defaultDueDateIsNowPlusOneHour() {
        let fixed = Calendar(identifier: .gregorian)
            .date(from: DateComponents(year: 2026, month: 5, day: 31, hour: 10, minute: 0))!
        let v = ComposeViewModel(repo: repo, now: { fixed })
        XCTAssertEqual(v.dueDate, fixed.addingTimeInterval(3600))
    }

    /// 新建一次性任务，时间早于现在 -> 抛 pastTime、不落库。
    func test_save_newOnce_pastTime_throwsAndNotPersisted() {
        let fixed = Calendar(identifier: .gregorian)
            .date(from: DateComponents(year: 2026, month: 5, day: 31, hour: 10, minute: 0))!
        let v = ComposeViewModel(repo: repo, now: { fixed })
        v.title = "迟到的事"
        v.type = .once
        v.dueDate = fixed.addingTimeInterval(-60)   // 比 now 早 1 分钟
        XCTAssertThrowsError(try v.save()) { error in
            XCTAssertEqual(error as? ComposeError, .pastTime)
        }
        XCTAssertEqual(try! repo.all().count, 0)
    }

    /// 编辑已过期的一次性任务（只改标题、时间仍在过去）-> 不被 pastTime 拦截，可保存。
    func test_save_editExpiredOnce_notBlocked() throws {
        let past = Date().addingTimeInterval(-86400)   // 昨天
        let r = try repo.create(title: "旧", type: .once, dueDate: past,
                                calendarKind: .gregorian, notifyAdvanceDays: 0)
        let editVm = ComposeViewModel(repo: repo, editing: r)
        editVm.title = "改标题"
        XCTAssertNoThrow(try editVm.save())
        XCTAssertEqual(try repo.all().first?.title, "改标题")
    }
```

> `ComposeError` 需 `Equatable` 才能 `error as? ComposeError == .pastTime`（Step 3 一并加）。

- [ ] **Step 2: 运行确认新用例失败**

```bash
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:NiannianTests/ComposeViewModelTests
```
Expected: 失败（`ComposeError.pastTime` / `Equatable` 未定义；默认时间不等于 +1h）。

- [ ] **Step 3: 实现 ComposeViewModel**

(a) 错误枚举加 `pastTime` 并 `Equatable`：

```swift
/// Compose 层的业务错误。
enum ComposeError: Error, Equatable { case emptyTitle, pastTime }
```

(b) 存 `now` 闭包：在属性区（`private let editing: Reminder?` 之后）加：

```swift
    /// 注入的「现在」，供保存时校验过去时间用；默认系统时钟。
    private let now: () -> Date
```

(c) 构造器：`now` 改 `@escaping` 并存储，默认时间改 +1h：

```swift
    init(repo: ReminderRepository, scheduler: NotificationScheduler? = nil, editing: Reminder? = nil,
         now: @escaping () -> Date = { Date() }) {
        self.repo = repo
        self.scheduler = scheduler
        self.editing = editing
        self.now = now
        let nowValue = now()
        dueDate = nowValue.addingTimeInterval(3600)    // 新建态默认「当前 + 1 小时」
        onceLowerBound = min(nowValue, editing?.dueDate ?? nowValue)
        if let e = editing {
            title = e.title
            type = e.type
            dueDate = e.dueDate
            calendarKind = e.calendarKind
            category = e.category
        }
    }
```

(d) `save()`：加新建-过去时间校验，去掉静默夹紧（用 `dueDate` 直存）：

```swift
    func save() throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ComposeError.emptyTitle }
        // 仅「新建的一次性任务」拦截过去时间（面板长开导致时间流逝时兜底）。
        // 编辑态不拦：允许编辑已过期任务、不强行抬高其时间。
        if editing == nil && type == .once && dueDate < now() { throw ComposeError.pastTime }
        let finalTitle = String(trimmed.prefix(Self.maxTitleLength))
        let kind: CalendarKind = type == .anniversary ? calendarKind : .gregorian
        let cat: AnniversaryCategory = type == .anniversary ? category : .other
        if let e = editing {
            try repo.update(e) { r in
                r.title = finalTitle
                r.type = type
                r.dueDate = dueDate
                r.calendarKind = kind
                r.category = cat
            }
            if let scheduler { Task { await scheduler.schedule(e) } }
        } else {
            let r = try repo.create(
                title: finalTitle,
                type: type,
                dueDate: dueDate,
                calendarKind: kind,
                category: cat,
                notifyAdvanceDays: 0
            )
            if let scheduler { Task { await scheduler.schedule(r) } }
        }
    }
```

> 同时删除原 `save()` 里的 `let finalDue = type == .once ? max(dueDate, onceLowerBound) : dueDate` 及其上方两行注释（已被上面整体替换）。

- [ ] **Step 4: 运行确认通过**

```bash
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:NiannianTests/ComposeViewModelTests
```
Expected: PASS（含改动后的旧用例 + 3 个新用例）。

- [ ] **Step 5: 提交**

```bash
git add Niannian/Features/Compose/ComposeViewModel.swift NiannianTests/ComposeViewModelTests.swift
git commit -m "feat: 一次性默认时间 +1h，新建拦截过去时间(pastTime)，去静默夹紧"
```

---

### Task 6: ComposeSheet 时间过去的内联软提示

**Files:**
- Modify: `Niannian/Features/Compose/ComposeSheet.swift`（`dateSection`、`save()`、加 `@State`）
- Modify: `Niannian/Resources/Localizable.xcstrings`（增 `compose_time_past`）

- [ ] **Step 1: 增 i18n key `compose_time_past`**

```bash
python3 - <<'PY'
import json
p = "Niannian/Resources/Localizable.xcstrings"
d = json.load(open(p, encoding="utf-8"))
def unit(v): return {"stringUnit": {"state": "translated", "value": v}}
d["strings"]["compose_time_past"] = {
    "extractionState": "manual",
    "localizations": {
        "zh-Hans": unit("时间已过，请重选"),
        "zh-Hant": unit("時間已過，請重選"),
        "en": unit("That time has passed — please pick a later time."),
        "ja": unit("その時刻は過ぎています。後の時刻を選んでください。"),
        "ko": unit("이미 지난 시간이에요. 이후 시간을 선택해 주세요."),
        "de": unit("Dieser Zeitpunkt liegt in der Vergangenheit – bitte wähle einen späteren."),
        "fr": unit("Cet horaire est déjà passé — choisis un horaire ultérieur."),
        "es": unit("Esa hora ya pasó: elige una hora posterior."),
    },
}
json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print("added compose_time_past; total keys:", len(d["strings"]))
PY
```
Expected: 输出 `added compose_time_past; total keys: 125`。

- [ ] **Step 2: 加 `@State` 错误标志**

`ComposeSheet` 在 `@State private var titleHasError = false` 下方加：

```swift
    @State private var timeHasError = false
```

- [ ] **Step 3: `dateSection` 加内联错误文案 + 改时间时清除**

把整个 `dateSection` 替换为（在卡片下方追加红字，并在 `dueBinding` 的 setter 里清错误）：

```swift
    /// 日期时间行：卡片内「什么时候」标签 + 紧凑选择器，pill 跟随主题色。
    /// 一次性时间早于现在时，卡片下方显示内联红字提示。
    @ViewBuilder private var dateSection: some View {
        if let vm {
            let dueBinding = Binding(get: { vm.dueDate }, set: { vm.dueDate = $0; timeHasError = false })
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(loc("compose_when"))
                        .font(.system(size: 15))
                        .foregroundStyle(ColorTokens.textSecondary)
                    Spacer()
                    // 一次性任务限制不早于 onceLowerBound；纪念日不限，可选任意（含过去）日期。
                    Group {
                        if vm.type == .anniversary {
                            DatePicker("", selection: dueBinding,
                                       displayedComponents: [.date, .hourAndMinute])
                        } else {
                            DatePicker("", selection: dueBinding, in: vm.onceLowerBound...,
                                       displayedComponents: [.date, .hourAndMinute])
                        }
                    }
                    .labelsHidden()
                    .datePickerStyle(.compact)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(ColorTokens.card)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .tint(theme.primaryDeep)

                if timeHasError {
                    Text(loc("compose_time_past"))
                        .font(.system(size: 12))
                        .foregroundStyle(ColorTokens.danger)
                        .padding(.horizontal, 4)
                }
            }
            .padding(.horizontal, 24)
        }
    }
```

- [ ] **Step 4: `save()` 区分 pastTime**

把 `save()` 替换为：

```swift
    /// 保存：验证标题/时间 -> 写入 -> 震动 + 音效 -> dismiss。
    private func save() {
        guard let vm else { return }
        do {
            try vm.save()
            Haptic.fire(.light)
            SoundPlayer.shared.play(.create)
            dismiss()
        } catch ComposeError.pastTime {
            timeHasError = true
        } catch {
            titleHasError = true
        }
    }
```

- [ ] **Step 5: 编译验证**

```bash
make build && make test-build
```
Expected: BUILD SUCCEEDED。

- [ ] **Step 6: 目视验证（模拟器）**

- 新建一次性任务：默认时间为当前 +1 小时；日期选择器无法选到早于现在。
- 构造过去时间触发（把选择器停在临界、等 1 分钟再点保存，或临时调系统时间）：保存被拦，日期卡片下方出现红字「时间已过，请重选」，再次改时间后红字消失。

- [ ] **Step 7: 提交**

```bash
git add Niannian/Features/Compose/ComposeSheet.swift Niannian/Resources/Localizable.xcstrings
git commit -m "feat: 一次性时间过去时保存内联软提示（compose_time_past）"
```

---

### Task 7: 过期一次性任务「已过期」分组置顶

**Files:**
- Modify: `Niannian/Features/Home/HomeSection.swift`
- Modify: `Niannian/Features/Home/HomeViewModel.swift:42-58`（`group`）
- Modify: `Niannian/Features/Home/HomeView.swift`（分组标题色 + 传 `isExpired`）
- Modify: `Niannian/Features/Home/ReminderRow.swift`（加 `isExpired`）
- Modify: `Niannian/Resources/Localizable.xcstrings`（增 `home_section_expired`）
- Test: `NiannianTests/HomeViewModelTests.swift`

- [ ] **Step 1: 写失败测试**

在 `HomeViewModelTests.swift` 追加（`now = 2026-05-28 10:00`，复用既有 `makeDate` / `now`）：

```swift
    /// 一次性任务时刻已过 -> 进「已过期」分组。
    func test_once_pastTime_groupedInExpired() throws {
        _ = try repo.create(title: "迟到", type: .once, dueDate: makeDate(2026, 5, 28, 9, 0),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                    calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        XCTAssertEqual(g[.expired]?.count, 1)
        XCTAssertNil(g[.today])
    }

    /// 一次性任务今天但还没到点 -> 进「今天」，不进「已过期」。
    func test_once_todayFuture_groupedInToday() throws {
        _ = try repo.create(title: "稍后", type: .once, dueDate: makeDate(2026, 5, 28, 15, 0),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                    calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        XCTAssertEqual(g[.today]?.count, 1)
        XCTAssertNil(g[.expired])
    }

    /// 纪念日永不进「已过期」（下一次发生恒在未来）。
    func test_anniversary_neverExpired() throws {
        _ = try repo.create(title: "生日", type: .anniversary, dueDate: makeDate(2020, 5, 28, 9, 0),
                             calendarKind: .gregorian, category: .birthday, notifyAdvanceDays: 0)
        let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                    calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        XCTAssertNil(g[.expired])
    }
```

- [ ] **Step 2: 运行确认失败**

```bash
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:NiannianTests/HomeViewModelTests
```
Expected: 失败（`HomeSection.expired` 未定义 / 过期项仍落 `.today`）。

- [ ] **Step 3a: `HomeSection` 加 `.expired`（置顶）**

整体替换 `HomeSection.swift`：

```swift
import SwiftUI

enum HomeSection: String, CaseIterable, Identifiable {
    case expired, today, tomorrow, thisWeek, upcoming
    // 注意：无 .done — 完成即销毁，不存在"已完成"区
    // .expired 仅收纳已过点的一次性任务（派生状态，不落库）

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .expired:  loc("home_section_expired")
        case .today:    loc("home_section_today")
        case .tomorrow: loc("home_section_tomorrow")
        case .thisWeek: loc("home_section_thisweek")
        case .upcoming: loc("home_section_upcoming")
        }
    }
}
```

- [ ] **Step 3b: `HomeViewModel.group` 加过期分支**

把 `group(...)` 内的循环体（行 45-56，`for r in reminders { … }`）替换为：

```swift
        for r in reminders {
            guard let occurrence = calculator.next(after: now, dueDate: r.dueDate, type: r.type, calendarKind: r.calendarKind) else { continue }
            let days = DaysUntil.days(from: now, to: occurrence)
            // 纪念日超出提前窗口则不在首页展示(仍可在纪念日列表页看到)
            if r.type == .anniversary && days > advanceDays { continue }
            let section: HomeSection
            if r.type == .once && occurrence < now {
                section = .expired                       // 一次性过点即进「已过期」
            } else if days <= 0 {
                section = .today                         // 今天且未过点
            } else if days == 1 {
                section = .tomorrow
            } else if cal.isDate(occurrence, equalTo: now, toGranularity: .weekOfYear) {
                section = .thisWeek
            } else {
                section = .upcoming
            }
            result[section, default: []].append(r)
        }
```

> 说明：once 任务 `occurrence == dueDate`；`occurrence < now` 走时间级比较（过点即进），与 `days`（日级）解耦。纪念日 `occurrence` 恒在未来，`occurrence < now` 为假，永不进 `.expired`。

- [ ] **Step 4: 运行确认通过**

```bash
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test -only-testing:NiannianTests/HomeViewModelTests
```
Expected: PASS（含既有用例 + 3 个新用例）。

- [ ] **Step 5: 增 i18n key `home_section_expired`**

```bash
python3 - <<'PY'
import json
p = "Niannian/Resources/Localizable.xcstrings"
d = json.load(open(p, encoding="utf-8"))
def unit(v): return {"stringUnit": {"state": "translated", "value": v}}
d["strings"]["home_section_expired"] = {
    "extractionState": "manual",
    "localizations": {
        "zh-Hans": unit("已过期"),
        "zh-Hant": unit("已過期"),
        "en": unit("Overdue"),
        "ja": unit("期限切れ"),
        "ko": unit("기한 지남"),
        "de": unit("Überfällig"),
        "fr": unit("En retard"),
        "es": unit("Vencido"),
    },
}
json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print("added home_section_expired; total keys:", len(d["strings"]))
PY
```
Expected: 输出 `added home_section_expired; total keys: 126`。

- [ ] **Step 6: `ReminderRow` 加 `isExpired`，时间标红**

`ReminderRow.swift`：在属性区 `let theme: ThemePalette` 下方加：

```swift
    /// 是否过期（一次性任务过点）。仅影响时间文字颜色。
    var isExpired: Bool = false
```

把时间 `Text(timeLabel)` 的 `.foregroundStyle` 改为：

```swift
                Text(timeLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isExpired ? ColorTokens.danger : theme.primaryDeep)
```

- [ ] **Step 7: `HomeView` 分组标题色 + 传 `isExpired`**

(a) `listBody` 的 header（行 109-112）改为：

```swift
                    } header: {
                        Text(section.titleKey)
                            .font(.system(size: 12, weight: .semibold)).tracking(1.2)
                            .foregroundStyle(section == .expired ? ColorTokens.danger : ColorTokens.textDisabled)
                    }
```

(b) `row(_:)` 里的 `ReminderRow(...)`（行 133）传入过期标志：

```swift
                ReminderRow(reminder: r, onTapCheck: { requestComplete(r) }, theme: theme,
                            isExpired: r.type == .once && r.dueDate < Date())
```

- [ ] **Step 8: 编译验证**

```bash
make build && make test-build
```
Expected: BUILD SUCCEEDED。

- [ ] **Step 9: 目视验证（模拟器）**

- 造一条过点的一次性任务（昨天 / 今天更早时刻）：首页顶部出现红色「已过期」分组，其行时间为红色；今天未到点的任务仍在「今天」。
- 参照原型 `docs/mockup.html` 主页②。

- [ ] **Step 10: 提交**

```bash
git add Niannian/Features/Home/HomeSection.swift Niannian/Features/Home/HomeViewModel.swift \
        Niannian/Features/Home/HomeView.swift Niannian/Features/Home/ReminderRow.swift \
        Niannian/Resources/Localizable.xcstrings NiannianTests/HomeViewModelTests.swift
git commit -m "feat: 过期一次性任务「已过期」分组置顶（过点即进，时间标红）"
```

---

### Task 8: 全量回归 + 收尾

**Files:** 无（仅验证）

- [ ] **Step 1: 重新生成 + 全量测试**

```bash
make generate
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' test
```
Expected: 全部测试 PASS（LunarFormatterTests / AppLanguageTests / ComposeViewModelTests / HomeViewModelTests / NextOccurrenceCalculatorTests / LunarConverterTests 等）。

- [ ] **Step 2: 残留引用扫描**

```bash
grep -rn "showLunar\|settings_show_lunar\|settings_section_lunar" Niannian --include="*.swift"
grep -rn "showLunar" Niannian/Resources/Localizable.xcstrings
```
Expected: 均无输出（已彻底移除）。

- [ ] **Step 3: 对照 spec 验收**

逐条核对 `docs/superpowers/specs/2026-05-31-anniversary-lunar-and-once-time-design.md` 的目标项是否都已实现（农历 zh+ko 双历、删开关、+1h、过去拦截、已过期分组）。

---

## Self-Review

**1. Spec 覆盖：**
- 农历范围 zh+ko + 本地化串 → Task 1（lunarStyle）+ Task 2（LunarFormatter）✓
- 双历显示（农历项双显 / 公历项单 / 非 zh-ko 回退）→ Task 3 ✓
- 删 showLunar 全链路 + compose 门控改 locale → Task 4 ✓
- 一次性默认 +1h + 选择器下限 + 保存兜底软提示 + 去静默夹紧 → Task 5（逻辑）+ Task 6（UI 提示）✓
- 过期分组置顶 + 过点即进 + today 改判 + 不落库 → Task 7 ✓
- i18n 增删 → Task 4（删 2）/ Task 6（增 compose_time_past）/ Task 7（增 home_section_expired）✓
- 测试计划（LunarFormatter / AppLanguage / Compose / Home）→ 各任务含 ✓

**2. 占位符扫描：** 无 TBD / TODO；所有代码步骤含完整代码与预期输出。

**3. 类型一致性：**
- `AppLanguage.LunarStyle`（.zh/.ko）、`lunarStyle(_:systemPreferred:)`、`usesLunar(_:systemPreferred:)` 在 Task 1 定义，Task 2（LunarFormatter）/ Task 4（ComposeSheet 门控）一致引用。
- `LunarFormatter().string(for:language:)` 签名在 Task 2 定义，Task 3 一致调用。
- `ComposeError`（.emptyTitle/.pastTime, Equatable）在 Task 5 定义，Task 6 的 `catch ComposeError.pastTime` 一致。
- `HomeSection.expired` 在 Task 7 Step 3a 定义，group/HomeView 一致引用。
- `ReminderRow(isExpired:)` 默认参数在 Task 7 Step 6 定义，HomeView 调用一致；其余调用方（Preview）依赖默认值。
- i18n key（`compose_time_past` / `home_section_expired`）的增（Task 6/7）与用（ComposeSheet / HomeSection）一致；删（`settings_show_lunar` / `settings_section_lunar`）与去引用（Task 4）一致。

**风险/实现期注意：**
- `LunarFormatter` 用确定性手工映射，已规避 DateFormatter 历法输出不确定性；月名采用 正月/二月…冬月/腊月 传统写法（若产品想用 十一月/十二月，仅改 `zhMonths` 常量 + 对应测试）。
- 韩语农历与本国 음력 偶发差一天（Foundation 限制，spec 已接受）。
- compose 段控件 vs 单 Toggle 的形态保留段控件（spec 记载，未在本计划改动控件类型）。
