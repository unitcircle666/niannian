# 纪念日增强 · 二次确认 · 编辑 · 内置音效 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 按 `docs/mockup.html` v3 原型，给念念加：纪念日类型/列表/编辑/全局提前提醒、一次性任务右滑删除、完成与删除的二次确认（含"不再提示"）、内置情绪化音效、解锁成功反馈。

**Architecture:** 沿用现有 Feature × Core 分层与 iOS 17 `@Observable` + `@MainActor` + SwiftData 单持久层。新增视图全部走 `ColorTokens`/`theme` token 与 SF Symbols，严守 CLAUDE.md「完成即销毁」「中性极简」两条红线——本计划只在"删除/完成"上加二次确认，**不引入回收站/撤销/已完成列表/统计**。音效从"用户可选"改为"按动作内置"，仍走 `AVAudioSession.ambient`（跟随系统静音键）。Home 列表从 `ScrollView+LazyVStack` 重构为 `List + .swipeActions` 以获得原生右滑删除。

**Tech Stack:** SwiftUI · SwiftData · StoreKit 2 · UserNotifications · AVFoundation · XCTest · xcodegen

---

## 全局设计决策（执行前先读）

1. **数据模型加字段（lightweight migration）**：`Reminder` 加 `categoryRaw: String = "other"`（仅纪念日有意义）。SwiftData 对"加带默认值的非可选属性"自动轻量迁移，旧库无需手写 migration plan。`notifyAdvanceDays` 字段**保留不删**（删字段会触发迁移复杂度 + 破坏备份格式），但新逻辑不再读它，Compose 不再写它（恒 0）。

2. **三处新偏好走 `@AppStorage`（UserDefaults）**：
   - `settings.skipDeleteConfirm: Bool = false` —— 删除"不再提示"
   - `settings.skipCompleteConfirm: Bool = false` —— 完成"不再提示"
   - `settings.annivAdvanceDays: Int = 7` —— 纪念日全局提前天数（取值 0/3/7/15/30；30 = 每天提醒）

3. **音效内置映射**（复用现有 5 个 `.caf`，不新增文件）：
   | 动作 | AppSound | caf |
   |---|---|---|
   | 完成任务 | `.complete` | `ding` |
   | 新建保存 | `.create` | `drop` |
   | 删除 | `.delete` | `piano` |
   | 纪念日临近（打开 app 命中） | `.anniversary` | `bell` |
   | 解锁成功 | `.unlock` | `celebrate` |
   | 编辑保存 | 复用 `.create` | `drop` |

4. **Home 列表重构为 `List`**：用 `Section` + `.listRowBackground(.clear)` + `.listRowSeparator(.hidden)` + `.listRowInsets` 保持现有"悬浮卡片"视觉，换取原生 `.swipeActions` 右滑删除。这是本计划最大的视图改动，单独成 Phase 4。

5. **确认弹窗自定义**：SwiftUI 原生 `alert`/`confirmationDialog` 不支持"不再提示"勾选框，故新增可复用 `ConfirmDialog` overlay 组件（匹配原型居中卡片）。

6. **每加新 `.swift` 文件后必须 `make generate`**（xcodegen 把文件写进 git-ignored 的 `.xcodeproj`），否则不参与编译。每个 Phase 末统一 `make generate && make build` + 跑相关测试 + commit。

7. **i18n**：所有新文案走 `String(localized:)` / `LocalizedStringKey`，key 用 snake_case。新增 key 的中英文值集中在 Phase 8 落入 `Niannian/Resources/Localizable.xcstrings`；前序 Phase 先用 key，Phase 8 补值（构建期 `SWIFT_EMIT_LOC_STRINGS` 不会因缺值报错，运行时回退显示 key）。

---

## 文件结构总览

**新建：**
- `Niannian/Core/Storage/AnniversaryCategory.swift` —— 纪念日类型枚举（生日/结婚纪念日/其他）+ 图标 + i18n 名
- `Niannian/Core/Sound/AppSound.swift` —— 按动作内置音事件枚举 + caf 映射
- `Niannian/Core/Settings/AppSettings.swift` —— 集中 `@AppStorage` key 常量 + 默认值（避免散落字符串）
- `Niannian/Features/Shared/ConfirmDialog.swift` —— 可复用二次确认弹窗（含"不再提示"）
- `Niannian/Features/Anniversary/AnniversaryListView.swift` —— 纪念日列表二级页
- `Niannian/Features/Anniversary/AnniversaryIntroSheet.swift` —— 首次建纪念日哲学说明弹窗
- `Niannian/Features/Settings/AnnivAdvanceView.swift` —— 提前提醒设置子页
- `Niannian/Features/Paywall/UnlockSuccessView.swift` —— 解锁成功反馈屏

**修改：**
- `Niannian/Core/Storage/Reminder.swift` —— 加 `categoryRaw` + `category` computed
- `Niannian/Core/Storage/ReminderRepository.swift` —— `create` 加 `category` 参数
- `Niannian/Core/Sound/SoundPlayer.swift` —— `play(_:AppSound)`
- `Niannian/Core/Notifications/NotificationScheduler.swift` —— 全局提前/每天提醒
- `Niannian/Features/Home/HomeView.swift` —— List 重构 · 纪念日入口 · 过滤 · 确认弹窗接入
- `Niannian/Features/Home/HomeViewModel.swift` —— `group` 加 `advanceDays` 过滤纪念日
- `Niannian/Features/Home/ReminderRow.swift` —— 去掉内部完成动画/手势（完成改由 List 行触发确认）
- `Niannian/Features/Home/AnniversaryRow.swift` —— 按 `category` 显示图标 · `glow`/"将至"
- `Niannian/Features/Compose/ComposeSheet.swift` —— 双模式（新建/编辑）· 类型三选 · 去单条 advance · 删除按钮
- `Niannian/Features/Compose/ComposeViewModel.swift` —— `category` · 编辑态 · 去 advance
- `Niannian/Features/Settings/SettingsView.swift` —— 去音效行 · 加"纪念日 提前提醒"行 · 分组改名
- `Niannian/Features/Paywall/PaywallView.swift` —— 去"全部音效" feature · 购买成功转解锁屏
- `Niannian/NiannianApp.swift` —— 启动按全局 advanceDays 重排通知

**删除：**
- `Niannian/Features/Settings/SoundPickerView.swift`
- `Niannian/Core/Sound/SoundLibrary.swift`
- `Niannian/Core/Sound/SoundIdentifier.swift`（被 AppSound 取代；先确认无其它引用）

---

## Phase 1 — 数据模型：纪念日类型 `category`

**目标**：`Reminder` 能携带纪念日类型，旧库自动迁移，Repository 写入该字段。

### Task 1.1：新增 `AnniversaryCategory` 枚举

**Files:**
- Create: `Niannian/Core/Storage/AnniversaryCategory.swift`
- Test: `NiannianTests/AnniversaryCategoryTests.swift`

- [ ] **Step 1：写失败测试**

```swift
// NiannianTests/AnniversaryCategoryTests.swift
import XCTest
@testable import Niannian

/// 校验纪念日类型枚举的稳定 rawValue（用于持久化与备份）与图标映射。
final class AnniversaryCategoryTests: XCTestCase {

    /// rawValue 一旦改动会破坏旧库 / 备份，锁死。
    func test_rawValues_areStable() {
        XCTAssertEqual(AnniversaryCategory.birthday.rawValue, "birthday")
        XCTAssertEqual(AnniversaryCategory.wedding.rawValue, "wedding")
        XCTAssertEqual(AnniversaryCategory.other.rawValue, "other")
    }

    /// 未知 rawValue 回退到 other，保证旧数据 / 脏数据不崩。
    func test_unknownRaw_fallsBackToOther() {
        XCTAssertEqual(AnniversaryCategory(rawValue: "xxx") ?? .other, .other)
    }

    /// 每个类型都有 SF Symbol 图标名（非空）。
    func test_everyCase_hasIcon() {
        for c in AnniversaryCategory.allCases {
            XCTAssertFalse(c.iconName.isEmpty)
        }
    }
}
```

- [ ] **Step 2：跑测试确认失败**

Run: `xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 16' test -only-testing:NiannianTests/AnniversaryCategoryTests`
Expected: 编译失败 / `AnniversaryCategory` 未定义（先 `make generate` 让测试文件入项目）

- [ ] **Step 3：实现枚举**

```swift
// Niannian/Core/Storage/AnniversaryCategory.swift
import Foundation

/// 纪念日类型。仅 `ReminderType.anniversary` 有意义；决定卡片图标与列表分类。
/// rawValue 用于 SwiftData 持久化与 JSON 备份，禁止改动既有值。
enum AnniversaryCategory: String, Codable, CaseIterable {
    case birthday   // 生日
    case wedding    // 结婚纪念日
    case other      // 其他重要日子

    /// 卡片 / 选择器使用的 SF Symbol 矢量图标名（禁止 emoji，见 CLAUDE.md 视觉调性）。
    var iconName: String {
        switch self {
        case .birthday: return "gift"
        case .wedding:  return "heart"
        case .other:    return "calendar"
        }
    }

    /// 本地化显示名。
    var displayName: String {
        switch self {
        case .birthday: return String(localized: "anniv_cat_birthday")
        case .wedding:  return String(localized: "anniv_cat_wedding")
        case .other:    return String(localized: "anniv_cat_other")
        }
    }
}
```

- [ ] **Step 4：`make generate` 并跑测试确认通过**

Run: `make generate && xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 16' test -only-testing:NiannianTests/AnniversaryCategoryTests`
Expected: PASS（displayName 运行时回退显示 key，不影响断言）

- [ ] **Step 5：commit**

```bash
git add Niannian/Core/Storage/AnniversaryCategory.swift NiannianTests/AnniversaryCategoryTests.swift project.yml Niannian.xcodeproj
git commit -m "feat: 新增纪念日类型 AnniversaryCategory 枚举"
```

### Task 1.2：`Reminder` 加 `category` 字段 + Repository 写入

**Files:**
- Modify: `Niannian/Core/Storage/Reminder.swift`
- Modify: `Niannian/Core/Storage/ReminderRepository.swift:12-30`
- Test: `NiannianTests/ReminderRepositoryTests.swift`（追加用例）

- [ ] **Step 1：写失败测试（追加到 ReminderRepositoryTests）**

```swift
/// 创建纪念日时 category 落库；默认 other。
func test_create_persistsCategory() throws {
    let r = try repo.create(title: "妈妈生日", type: .anniversary, dueDate: Date(),
                            calendarKind: .lunar, category: .birthday, notifyAdvanceDays: 0)
    XCTAssertEqual(r.category, .birthday)
    XCTAssertEqual(try repo.all().first?.category, .birthday)
}

/// 不传 category 时默认 other（向后兼容旧调用）。
func test_create_defaultCategoryIsOther() throws {
    let r = try repo.create(title: "X", type: .once, dueDate: Date(),
                            calendarKind: .gregorian, notifyAdvanceDays: 0)
    XCTAssertEqual(r.category, .other)
}
```

- [ ] **Step 2：跑测试确认失败**

Run: `xcodebuild ... test -only-testing:NiannianTests/ReminderRepositoryTests`
Expected: 编译失败（`create` 无 `category` 参数 / `Reminder.category` 不存在）

- [ ] **Step 3：改 `Reminder.swift`**

在 `var notifyAdvanceDays: Int` 下方加存储属性，在 `calendarKind` computed 下方加 `category` computed，并给 `init` 加带默认值的参数：

```swift
    var notifyAdvanceDays: Int
    var categoryRaw: String = "other"   // 仅 anniversary 有意义；SwiftData 轻量迁移默认值
    var createdAt: Date
```

```swift
    /// 纪念日类型。非 anniversary 时该值无业务意义，保持 other。
    var category: AnniversaryCategory {
        get { AnniversaryCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }
```

`init` 增参（放在 `notifyAdvanceDays` 之后、保留默认值不破坏旧调用）：

```swift
    init(
        title: String,
        type: ReminderType,
        dueDate: Date,
        calendarKind: CalendarKind = .gregorian,
        notifyAdvanceDays: Int = 0,
        category: AnniversaryCategory = .other
    ) {
        self.id = UUID()
        self.title = title
        self.typeRaw = type.rawValue
        self.dueDate = dueDate
        self.calendarRaw = calendarKind.rawValue
        self.notifyAdvanceDays = notifyAdvanceDays
        self.categoryRaw = category.rawValue
        self.createdAt = Date()
    }
```

- [ ] **Step 4：改 `ReminderRepository.create`**

```swift
    /// 创建并持久化一条提醒。`category` 仅对 anniversary 有意义，once 传默认 other。
    @discardableResult
    func create(
        title: String,
        type: ReminderType,
        dueDate: Date,
        calendarKind: CalendarKind,
        category: AnniversaryCategory = .other,
        notifyAdvanceDays: Int
    ) throws -> Reminder {
        let r = Reminder(
            title: title,
            type: type,
            dueDate: dueDate,
            calendarKind: calendarKind,
            notifyAdvanceDays: notifyAdvanceDays,
            category: category
        )
        context.insert(r)
        try context.save()
        return r
    }
```

- [ ] **Step 5：跑测试确认通过**

Run: `xcodebuild ... test -only-testing:NiannianTests/ReminderRepositoryTests`
Expected: PASS（全部既有 + 2 新用例）

- [ ] **Step 6：commit**

```bash
git add Niannian/Core/Storage/Reminder.swift Niannian/Core/Storage/ReminderRepository.swift NiannianTests/ReminderRepositoryTests.swift
git commit -m "feat: Reminder 加 category 字段，Repository 写入纪念日类型"
```

---

## Phase 2 — 音效内置化（AppSound）

**目标**：音效按动作内置触发，移除用户选择；保留系统静音跟随。

### Task 2.1：新增 `AppSound`，重构 `SoundPlayer`

**Files:**
- Create: `Niannian/Core/Sound/AppSound.swift`
- Modify: `Niannian/Core/Sound/SoundPlayer.swift`
- Test: `NiannianTests/AppSoundTests.swift`

- [ ] **Step 1：写失败测试**

```swift
// NiannianTests/AppSoundTests.swift
import XCTest
@testable import Niannian

/// 校验动作→caf 文件名映射稳定，且对应文件在 bundle 内存在。
final class AppSoundTests: XCTestCase {

    func test_fileNameMapping() {
        XCTAssertEqual(AppSound.complete.fileName, "ding")
        XCTAssertEqual(AppSound.create.fileName, "drop")
        XCTAssertEqual(AppSound.delete.fileName, "piano")
        XCTAssertEqual(AppSound.anniversary.fileName, "bell")
        XCTAssertEqual(AppSound.unlock.fileName, "celebrate")
    }

    /// 每个映射的 caf 都真实打包进 main bundle（防止改名漏带资源）。
    func test_everySound_resourceExists() {
        for s in AppSound.allCases {
            XCTAssertNotNil(Bundle.main.url(forResource: s.fileName, withExtension: "caf"),
                            "缺少音频资源 \(s.fileName).caf")
        }
    }
}
```

- [ ] **Step 2：跑测试确认失败**

Run: `make generate && xcodebuild ... test -only-testing:NiannianTests/AppSoundTests`
Expected: `AppSound` 未定义

- [ ] **Step 3：实现 `AppSound`**

```swift
// Niannian/Core/Sound/AppSound.swift
import Foundation

/// 按"动作"内置的情绪化音效事件。用户不可选，跟随系统静音键。
/// 复用现有 5 个合成 caf（见 scripts/generate_sounds.py），不新增资源。
enum AppSound: String, CaseIterable {
    case complete      // 完成一次性任务
    case create        // 新建 / 编辑保存
    case delete        // 删除（释然，非负面非庆祝）
    case anniversary   // 打开 app 命中临近纪念日
    case unlock        // 购买解锁成功

    /// 映射到 Resources/Sounds/ 下的 caf 文件名（不含扩展名）。
    var fileName: String {
        switch self {
        case .complete:    return "ding"
        case .create:      return "drop"
        case .delete:      return "piano"
        case .anniversary: return "bell"
        case .unlock:      return "celebrate"
        }
    }
}
```

- [ ] **Step 4：重构 `SoundPlayer.play`**

```swift
// Niannian/Core/Sound/SoundPlayer.swift
import AVFoundation

/// 单例音效播放器。按动作播放内置音；AVAudioSession 用 .ambient，
/// 因此自动遵循系统静音键（静音时不响），无需独立开关。
@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()
    private var player: AVAudioPlayer?

    private init() {}

    /// 播放某个动作对应的内置音。资源缺失或会话异常时静默跳过，不影响主流程。
    func play(_ sound: AppSound) {
        guard let url = Bundle.main.url(forResource: sound.fileName, withExtension: "caf") else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            player?.play()
        } catch {
            // 静默失败 — 音效非关键路径
        }
    }
}
```

- [ ] **Step 5：跑测试确认通过**

Run: `xcodebuild ... test -only-testing:NiannianTests/AppSoundTests`
Expected: PASS

- [ ] **Step 6：commit**

```bash
git add Niannian/Core/Sound/AppSound.swift Niannian/Core/Sound/SoundPlayer.swift NiannianTests/AppSoundTests.swift project.yml Niannian.xcodeproj
git commit -m "feat: 音效改为按动作内置 AppSound，重构 SoundPlayer"
```

### Task 2.2：删除 SoundPicker / SoundLibrary / SoundIdentifier，清理调用点

**Files:**
- Delete: `Niannian/Features/Settings/SoundPickerView.swift`
- Delete: `Niannian/Core/Sound/SoundLibrary.swift`
- Delete: `Niannian/Core/Sound/SoundIdentifier.swift`
- Modify: `Niannian/Features/Home/HomeView.swift`（去 `soundRaw` / 改 play 调用，详见 Phase 4）

- [ ] **Step 1：确认无残留引用**

Run: `grep -rn "SoundIdentifier\|SoundLibrary\|SoundPickerView\|settings.sound" Niannian --include="*.swift"`
Expected: 仅剩 `HomeView.swift`（Phase 4 会改）与 `SettingsView.swift`（Phase 8 会改）；记录这些点

- [ ] **Step 2：删除三个文件**

```bash
rm Niannian/Features/Settings/SoundPickerView.swift Niannian/Core/Sound/SoundLibrary.swift Niannian/Core/Sound/SoundIdentifier.swift
```

- [ ] **Step 3：临时让 HomeView 编译通过（最小改动）**

在 `Niannian/Features/Home/HomeView.swift` 把 `@AppStorage("settings.sound")` 行删除，`complete(_:)` 内 `SoundPlayer.shared.play(sound)` 改为 `SoundPlayer.shared.play(.complete)`，删除 `let sound = ...` 行。（完整 Home 重构在 Phase 4）

- [ ] **Step 4：`make generate && make build`**

Run: `make generate && make build`
Expected: BUILD SUCCEEDED

- [ ] **Step 5：commit**

```bash
git add -A
git commit -m "refactor: 移除用户可选音效（SoundPicker/Library/Identifier），改内置触发"
```

---

## Phase 3 — 基础组件：danger 色 · 设置常量 · 确认弹窗

**目标**：备好后续要用的可复用件。无逻辑分支，走构建验证。

### Task 3.1：加 `ColorTokens.danger` + `AppSettings` 常量

**Files:**
- Modify: `Niannian/Core/Theme/ColorTokens.swift:11`
- Create: `Niannian/Core/Settings/AppSettings.swift`

- [ ] **Step 1：`ColorTokens` 加低饱和柔红**

在 `static let success = Color(hex: 0xB5C99A)` 下方加：

```swift
    static let danger         = Color(hex: 0xC97D78)   // 低饱和柔红，用于删除（不刺眼，配中性调性）
```

- [ ] **Step 2：新增 `AppSettings`**

```swift
// Niannian/Core/Settings/AppSettings.swift
import Foundation

/// 集中管理 @AppStorage 的 key 与默认值，避免散落字符串拼写错误。
enum AppSettings {
    static let themeKey              = "settings.theme"
    static let hapticKey             = "settings.haptic"
    static let showLunarKey          = "settings.showLunar"
    static let skipDeleteConfirmKey  = "settings.skipDeleteConfirm"
    static let skipCompleteConfirmKey = "settings.skipCompleteConfirm"
    static let annivAdvanceDaysKey   = "settings.annivAdvanceDays"
    static let annivIntroSeenKey     = "guide.annivIntroSeen"

    static let defaultAdvanceDays = 7
    /// 提前提醒可选档位（天）；30 表示"到期前每天提醒"。
    static let advanceOptions = [0, 3, 7, 15, 30]
}
```

- [ ] **Step 3：`make generate && make build`**

Run: `make generate && make build`
Expected: BUILD SUCCEEDED

- [ ] **Step 4：commit**

```bash
git add Niannian/Core/Theme/ColorTokens.swift Niannian/Core/Settings/AppSettings.swift project.yml Niannian.xcodeproj
git commit -m "feat: 加 danger 色 token 与 AppSettings 常量"
```

### Task 3.2：新增可复用 `ConfirmDialog`

**Files:**
- Create: `Niannian/Features/Shared/ConfirmDialog.swift`

- [ ] **Step 1：实现组件**

```swift
// Niannian/Features/Shared/ConfirmDialog.swift
import SwiftUI

/// 可复用二次确认弹窗：居中卡片 + 可选"以后不再提示"勾选。
/// 用于完成 / 删除——SwiftUI 原生 alert 不支持勾选框，故自定义。
/// 不违反「完成即销毁」：确认后仍硬删除，只多一步可永久关闭的提示。
struct ConfirmDialog: View {
    let iconName: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let confirmText: LocalizedStringKey
    let isDestructive: Bool
    let theme: ThemePalette
    @Binding var dontAskAgain: Bool
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
                .onTapGesture(perform: onCancel)
            VStack(spacing: 0) {
                Image(systemName: iconName)
                    .font(.system(size: 30))
                    .foregroundStyle(isDestructive ? ColorTokens.danger : ColorTokens.success)
                    .padding(.bottom, 12)
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                    .padding(.bottom, 8)
                Text(message)
                    .font(.system(size: 13))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .padding(.bottom, 16)
                dontAskRow
                    .padding(.bottom, 18)
                buttons
            }
            .padding(EdgeInsets(top: 26, leading: 22, bottom: 16, trailing: 22))
            .frame(maxWidth: 300)
            .background(ColorTokens.card)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.28), radius: 30, y: 12)
            .padding(.horizontal, 30)
        }
        .transition(.opacity)
    }

    /// "以后不再提示"勾选行。勾选后由调用方写入对应 @AppStorage。
    private var dontAskRow: some View {
        Button(action: { dontAskAgain.toggle() }) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(ColorTokens.textDisabled, lineWidth: 1.5)
                        .frame(width: 20, height: 20)
                    if dontAskAgain {
                        RoundedRectangle(cornerRadius: 6).fill(ColorTokens.success).frame(width: 20, height: 20)
                        Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                    }
                }
                Text("confirm_dont_ask")
                    .font(.system(size: 13))
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .buttonStyle(.plain)
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            Button(action: onCancel) {
                Text("confirm_cancel")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ColorTokens.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(ColorTokens.canvas)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            Button(action: onConfirm) {
                Text(confirmText)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(confirmBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    @ViewBuilder private var confirmBackground: some View {
        if isDestructive {
            ColorTokens.danger
        } else {
            LinearGradient(colors: [theme.primary, theme.primaryDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}
```

- [ ] **Step 2：`make generate && make build`**

Run: `make generate && make build`
Expected: BUILD SUCCEEDED

- [ ] **Step 3：commit**

```bash
git add Niannian/Features/Shared/ConfirmDialog.swift project.yml Niannian.xcodeproj
git commit -m "feat: 新增可复用二次确认弹窗 ConfirmDialog"
```

---

## Phase 4 — Home 列表重构：右滑删除 + 完成/删除二次确认

**目标**：Home 改 `List` 拿原生右滑删除；勾选完成与右滑删除各弹 `ConfirmDialog`（除非已勾"不再提示"）；纪念日只在临近窗口内显示并 glow；接入音效/震动。本 Phase 是最大视图改动。

### Task 4.1：`HomeViewModel.group` 加 `advanceDays` 过滤纪念日

**Files:**
- Modify: `Niannian/Features/Home/HomeViewModel.swift`
- Test: `NiannianTests/HomeViewModelTests.swift`（追加）

- [ ] **Step 1：写失败测试**

```swift
/// 纪念日距今超过 advanceDays 时不进首页分组（首页默认不展示远期纪念日）。
func test_anniversary_beyondAdvanceWindow_excludedFromHome() throws {
    // now = 2026-05-28；纪念日 7/1（>7 天），advanceDays=7 → 不显示
    _ = try repo.create(title: "远期", type: .anniversary, dueDate: makeDate(2025, 7, 1, 9, 0),
                        calendarKind: .gregorian, category: .other, notifyAdvanceDays: 0)
    let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                calculator: NextOccurrenceCalculator(converter: LunarConverter()))
    XCTAssertTrue(g.values.allSatisfy { $0.isEmpty })
}

/// 纪念日落在 advanceDays 窗口内时进首页（按下一次发生分组）。
func test_anniversary_withinAdvanceWindow_shownOnHome() throws {
    // now = 2026-05-28；纪念日 5/30（2 天），advanceDays=7 → 显示
    _ = try repo.create(title: "近期", type: .anniversary, dueDate: makeDate(2025, 5, 30, 9, 0),
                        calendarKind: .gregorian, category: .birthday, notifyAdvanceDays: 0)
    let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                calculator: NextOccurrenceCalculator(converter: LunarConverter()))
    XCTAssertEqual(g.values.flatMap { $0 }.count, 1)
}

/// 一次性任务不受 advanceDays 影响（远期一次性仍显示在 upcoming）。
func test_once_notAffectedByAdvanceWindow() throws {
    _ = try repo.create(title: "远期一次性", type: .once, dueDate: makeDate(2026, 8, 1, 9, 0),
                        calendarKind: .gregorian, notifyAdvanceDays: 0)
    let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                calculator: NextOccurrenceCalculator(converter: LunarConverter()))
    XCTAssertEqual(g[.upcoming]?.count, 1)
}
```

- [ ] **Step 2：跑测试确认失败**

Run: `xcodebuild ... test -only-testing:NiannianTests/HomeViewModelTests`
Expected: 编译失败（`group` 无 `advanceDays` 参数）

- [ ] **Step 3：改 `group` 签名加过滤**

```swift
    /// 纯函数：把 reminders 按下一次发生时间分组。
    /// `advanceDays`：纪念日只在"距今 <= advanceDays"时进首页；一次性不受此限。
    static func group(
        _ reminders: [Reminder],
        now: Date,
        advanceDays: Int,
        calculator: NextOccurrenceCalculator
    ) -> [HomeSection: [Reminder]] {
        var result: [HomeSection: [Reminder]] = [:]
        let cal = Calendar(identifier: .gregorian)
        for r in reminders {
            guard let occurrence = calculator.next(after: now, dueDate: r.dueDate, type: r.type, calendarKind: r.calendarKind) else { continue }
            let days = DaysUntil.days(from: now, to: occurrence)
            // 纪念日超出提前窗口则不在首页展示（仍可在纪念日列表页看到）
            if r.type == .anniversary && days > advanceDays { continue }
            let section: HomeSection
            if days <= 0 { section = .today }
            else if days == 1 { section = .tomorrow }
            else if cal.isDate(occurrence, equalTo: now, toGranularity: .weekOfYear) { section = .thisWeek }
            else { section = .upcoming }
            result[section, default: []].append(r)
        }
        return result
    }
```

同步更新非静态 `reload` 调用（若保留），改为读取默认窗口：

```swift
    /// 接受 @Query 提供的 reminders，按全局提前窗口重算 grouped。
    func reload(reminders: [Reminder], advanceDays: Int) {
        grouped = Self.group(reminders, now: now(), advanceDays: advanceDays, calculator: calculator)
    }
```

并更新既有测试 `test_todayReminder_groupedInToday` 等对 `group`/`reload` 的调用，统一加 `advanceDays: 7` 实参（一次性测试不受影响，断言不变）。

- [ ] **Step 4：跑测试确认通过**

Run: `xcodebuild ... test -only-testing:NiannianTests/HomeViewModelTests`
Expected: PASS

- [ ] **Step 5：commit**

```bash
git add Niannian/Features/Home/HomeViewModel.swift NiannianTests/HomeViewModelTests.swift
git commit -m "feat: 首页纪念日按全局提前窗口过滤"
```

### Task 4.2：`AnniversaryRow` 按 category 显示图标 + glow/将至

**Files:**
- Modify: `Niannian/Features/Home/AnniversaryRow.swift`

- [ ] **Step 1：改 badge 用 `category.iconName`，加 `isNear` glow 与"将至"标签**

给 `AnniversaryRow` 加 `isNear: Bool` 入参（由父视图按是否在提前窗口内传入）。badge 改为：装饰主题保留 🎂，否则用 `reminder.category.iconName`。卡片在 `isNear` 时加描边光晕；标题后加"将至"胶囊。

```swift
struct AnniversaryRow: View {
    let reminder: Reminder
    let nextOccurrence: Date
    let daysUntil: Int
    let isNear: Bool
    let theme: ThemePalette

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white.opacity(0.72))
                    .frame(width: 44, height: 44)
                badge
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(reminder.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ColorTokens.textPrimary)
                    if isNear { nearbyTag }
                }
                HStack(spacing: 6) {
                    if reminder.calendarKind == .lunar {
                        Text("compose_label_lunar")
                            .font(.system(size: 11))
                            .padding(.horizontal, 8).padding(.vertical, 1)
                            .background(.white.opacity(0.8)).clipShape(Capsule())
                            .foregroundStyle(theme.primaryDeep)
                    }
                    Text(dateLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(theme.primaryDeep)
                }
            }
            Spacer()
            VStack(spacing: 2) {
                Text("\(daysUntil)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.primaryDeep)
                Text("reminder_anniv_days_unit")
                    .font(.system(size: 11))
                    .foregroundStyle(theme.primaryDeep)
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
        .background(
            LinearGradient(colors: [theme.primary.opacity(0.30), theme.primary.opacity(0.16)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            if isNear {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(theme.primary, lineWidth: 1.5)
            }
        }
    }

    /// 装饰主题 🎂；中性主题按类型用 SF Symbol（生日 gift / 结婚 heart / 其他 calendar）。
    @ViewBuilder private var badge: some View {
        if theme.isDecorative {
            Text("🎂").font(.system(size: 24))
        } else {
            Image(systemName: reminder.category.iconName)
                .font(.system(size: 20))
                .foregroundStyle(theme.primaryDeep)
        }
    }

    /// "将至"胶囊：临近窗口内的纪念日强调用。
    private var nearbyTag: some View {
        HStack(spacing: 3) {
            Image(systemName: "bell").font(.system(size: 9))
            Text("reminder_anniv_soon").font(.system(size: 11, weight: .medium))
        }
        .foregroundStyle(theme.primaryDeep)
        .padding(.horizontal, 8).padding(.vertical, 1)
        .background(.white.opacity(0.7)).clipShape(Capsule())
    }

    private var dateLabel: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMMMd")
        f.locale = Locale.current
        return f.string(from: nextOccurrence)
    }
}
```

更新 `#Preview` 加 `isNear: true`。

- [ ] **Step 2：`make build`**

Run: `make build`
Expected: BUILD SUCCEEDED

- [ ] **Step 3：commit**

```bash
git add Niannian/Features/Home/AnniversaryRow.swift
git commit -m "feat: 纪念日卡片按类型图标 + 临近 glow/将至标签"
```

### Task 4.3：`ReminderRow` 改为纯展示（完成由父触发）

**Files:**
- Modify: `Niannian/Features/Home/ReminderRow.swift`

- [ ] **Step 1：移除内部完成动画与点击手势**

List 行的完成动作改由父视图统一触发确认弹窗；`ReminderRow` 退化为纯展示卡片 + 完成圆圈回调。

```swift
import SwiftUI

/// 一次性任务行（纯展示）。完成圈点击只回调，确认/删除逻辑在 HomeView。
struct ReminderRow: View {
    let reminder: Reminder
    let onTapCheck: () -> Void
    let theme: ThemePalette

    var body: some View {
        HStack(spacing: 14) {
            Button(action: onTapCheck) {
                Circle()
                    .strokeBorder(ColorTokens.textDisabled, lineWidth: 1.5)
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                Text(timeLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.primaryDeep)
                Text(reminder.title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(ColorTokens.textPrimary)
            }
            Spacer()
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var timeLabel: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("ahmm")
        f.locale = Locale.current
        return f.string(from: reminder.dueDate)
    }
}
```

更新 `#Preview` 用 `onTapCheck: {}`。

- [ ] **Step 2：`make build`**

Run: `make build`
Expected: BUILD SUCCEEDED（HomeView 暂时编译报错由 Task 4.4 修；如需，先注释旧调用）

- [ ] **Step 3：commit**

```bash
git add Niannian/Features/Home/ReminderRow.swift
git commit -m "refactor: ReminderRow 退化为纯展示，完成动作上移"
```

### Task 4.4：HomeView 重构为 List + 右滑删除 + 双确认 + 纪念日入口

**Files:**
- Modify: `Niannian/Features/Home/HomeView.swift`（整体重写）

- [ ] **Step 1：重写 HomeView**

要点：
- `List { ForEach(HomeSection) { Section { rows } } }`，每行 `.listRowBackground(.clear)`/`.listRowSeparator(.hidden)`/`.listRowInsets`，`.listStyle(.plain)`，`.scrollContentBackground(.hidden)` + `ColorTokens.scaffold` 背景。
- 一次性行 `.swipeActions(edge: .trailing)` 提供"删除"。
- 完成圈点击 / 删除 swipe → 根据 `skipCompleteConfirm` / `skipDeleteConfirm` 决定直接执行或弹 `ConfirmDialog`（`pendingAction` 状态机）。
- header 右上加纪念日入口（`gift` 图标 NavigationLink → `AnniversaryListView`）+ 设置齿轮。
- 纪念日行 tap → 编辑（`editing` 状态打开 `ComposeSheet(editing:)`，Phase 5 接入；本 Task 先留 `editingReminder` 状态 + sheet 占位）。
- 完成执行：`Haptic.medium` + `SoundPlayer.play(.complete)` + `repo.delete` + cancel 通知。
- 删除执行：`Haptic.soft` + `SoundPlayer.play(.delete)` + `repo.delete` + cancel 通知。
- `grouped` 派生计算改传 `advanceDays`（读 `@AppStorage(AppSettings.annivAdvanceDaysKey)`）。

```swift
import SwiftUI
import SwiftData

/// 主页：一次性任务 + 临近纪念日，按时间分组。List 提供原生右滑删除。
/// 完成与删除均走二次确认（可"不再提示"），确认后硬删除（见「完成即销毁」）。
struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Reminder.dueDate, order: .forward) private var reminders: [Reminder]
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage(AppSettings.hapticKey) private var hapticEnabled: Bool = true
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @AppStorage(AppSettings.skipCompleteConfirmKey) private var skipCompleteConfirm: Bool = false
    @AppStorage(AppSettings.skipDeleteConfirmKey) private var skipDeleteConfirm: Bool = false

    @State private var showingCompose = false
    @State private var editingReminder: Reminder?
    @State private var pending: PendingAction?
    @State private var dontAskAgain = false
    @State private var confettiTrigger = 0
    @State private var toastVisible = false
    @State private var showingPaywall = false

    /// 待确认的动作（完成 / 删除某条）。
    private enum PendingAction: Identifiable {
        case complete(Reminder)
        case delete(Reminder)
        var id: String {
            switch self {
            case .complete(let r): return "c-\(r.id)"
            case .delete(let r):   return "d-\(r.id)"
            }
        }
    }

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    private var grouped: [HomeSection: [Reminder]] {
        HomeViewModel.group(reminders, now: Date(), advanceDays: advanceDays,
                            calculator: NextOccurrenceCalculator(converter: LunarConverter()))
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ColorTokens.scaffold.ignoresSafeArea()
                VStack(spacing: 0) {
                    header
                    content
                }
                fab
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingCompose) { ComposeSheet().presentationDetents([.medium, .large]) }
            .sheet(item: $editingReminder) { r in ComposeSheet(editing: r).presentationDetents([.medium, .large]) }
            .sheet(isPresented: $showingPaywall) { PaywallView() }
            .overlay { PetalConfetti(trigger: confettiTrigger, theme: theme) }
            .overlay(alignment: .bottom) { CompletionToast(visible: toastVisible, theme: theme).padding(.bottom, 100) }
            .overlay { confirmOverlay }
            .overlay(alignment: .top) { trialBannerOverlay }
        }
    }

    @ViewBuilder private var content: some View {
        let g = grouped
        if g.values.contains(where: { !$0.isEmpty }) {
            listBody(g)
        } else {
            Spacer(); EmptyStateView(theme: theme); Spacer()
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(dateString).font(.system(size: 13)).foregroundStyle(ColorTokens.textSecondary).tracking(0.5)
                Text("brand_name").font(.system(size: 32, weight: .bold))
            }
            Spacer()
            HStack(spacing: 2) {
                NavigationLink { AnniversaryListView() } label: {
                    Image(systemName: "gift").font(.system(size: 21)).foregroundStyle(ColorTokens.textSecondary).padding(6)
                }
                NavigationLink { SettingsView() } label: {
                    Image(systemName: "gearshape").font(.system(size: 21)).foregroundStyle(ColorTokens.textSecondary).padding(6)
                }
            }
        }
        .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 8)
    }

    private func listBody(_ g: [HomeSection: [Reminder]]) -> some View {
        List {
            ForEach(HomeSection.allCases) { section in
                if let items = g[section], !items.isEmpty {
                    Section {
                        ForEach(items) { r in row(r) }
                    } header: {
                        Text(section.titleKey)
                            .font(.system(size: 12, weight: .semibold)).tracking(1.2)
                            .foregroundStyle(ColorTokens.textDisabled)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
    }

    @ViewBuilder private func row(_ r: Reminder) -> some View {
        Group {
            if r.type == .anniversary {
                let next = NextOccurrenceCalculator(converter: LunarConverter())
                    .next(after: Date(), dueDate: r.dueDate, type: .anniversary, calendarKind: r.calendarKind) ?? r.dueDate
                AnniversaryRow(reminder: r, nextOccurrence: next,
                               daysUntil: DaysUntil.days(from: Date(), to: next), isNear: true, theme: theme)
                    .contentShape(Rectangle())
                    .onTapGesture { editingReminder = r }
            } else {
                ReminderRow(reminder: r, onTapCheck: { requestComplete(r) }, theme: theme)
                    .contentShape(Rectangle())
                    .onTapGesture { editingReminder = r }
            }
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) { requestDelete(r) } label: {
                Label("confirm_delete", systemImage: "trash")
            }
        }
    }

    private var fab: some View {
        Button(action: { showingCompose = true }) {
            Image(systemName: "plus")
                .font(.system(size: 28, weight: .light)).foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(LinearGradient(colors: [theme.primary, theme.primaryDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(Circle())
                .shadow(color: theme.primaryDeep.opacity(0.4), radius: 12, x: 0, y: 8)
        }
        .padding(.trailing, 24).padding(.bottom, 32)
    }

    @ViewBuilder private var confirmOverlay: some View {
        if let pending {
            switch pending {
            case .complete(let r):
                ConfirmDialog(iconName: "checkmark", title: "confirm_complete_title",
                              message: "confirm_complete_msg", confirmText: "confirm_complete_ok",
                              isDestructive: false, theme: theme, dontAskAgain: $dontAskAgain,
                              onCancel: dismissPending, onConfirm: { commitComplete(r) })
            case .delete(let r):
                ConfirmDialog(iconName: "trash", title: "confirm_delete_title",
                              message: "confirm_delete_msg", confirmText: "confirm_delete",
                              isDestructive: true, theme: theme, dontAskAgain: $dontAskAgain,
                              onCancel: dismissPending, onConfirm: { commitDelete(r) })
            }
        }
    }

    @ViewBuilder private var trialBannerOverlay: some View {
        if !Entitlements.shared.isLifetimeUnlocked {
            TrialBanner(daysLeft: TrialState.default.remainingDays(now: Date()), theme: theme,
                        onTap: { showingPaywall = true })
                .padding(.top, 110)
        }
    }

    // MARK: - 完成

    private func requestComplete(_ r: Reminder) {
        if skipCompleteConfirm { commitComplete(r) } else { dontAskAgain = false; pending = .complete(r) }
    }
    private func commitComplete(_ r: Reminder) {
        if dontAskAgain { skipCompleteConfirm = true }
        pending = nil
        if hapticEnabled { Haptic.fire(.medium) }
        SoundPlayer.shared.play(.complete)
        confettiTrigger &+= 1
        toastVisible = true
        delete(r)
        Task { try? await Task.sleep(nanoseconds: 1_500_000_000); await MainActor.run { toastVisible = false } }
    }

    // MARK: - 删除

    private func requestDelete(_ r: Reminder) {
        if skipDeleteConfirm { commitDelete(r) } else { dontAskAgain = false; pending = .delete(r) }
    }
    private func commitDelete(_ r: Reminder) {
        if dontAskAgain { skipDeleteConfirm = true }
        pending = nil
        if hapticEnabled { Haptic.fire(.soft) }
        SoundPlayer.shared.play(.delete)
        delete(r)
    }

    private func dismissPending() { pending = nil }

    /// 统一硬删除 + 取消其通知。无回收站（见 CLAUDE.md 核心哲学）。
    private func delete(_ r: Reminder) {
        let id = r.id
        try? ReminderRepository(context: context).delete(r)
        Task {
            let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
            await scheduler.cancel(reminderId: id)
        }
    }

    private var dateString: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMMdEEEE")
        f.locale = Locale.current
        return f.string(from: Date())
    }
}
```

> 注：`ComposeSheet(editing:)` 与 `AnniversaryListView` 在 Phase 5/6 实现；本 Task 完成后若它们尚不存在，可先建空壳（`struct AnniversaryListView: View { var body: some View { Text("") } }` / 给 `ComposeSheet` 加 `init(editing:)` 占位）让 Home 编译过，Phase 5/6 再填充。

- [ ] **Step 2：建占位让其编译（若 Phase 5/6 未完成）**

为 `ComposeSheet` 临时加 `init(editing: Reminder? = nil)`；新建临时 `AnniversaryListView` 空壳文件。`make generate && make build`。

- [ ] **Step 3：手动验证（模拟器）**

Run: `/run`（或 `xcodebuild ... | xcrun simctl`）启动，验证：列表显示、右滑出现删除、点完成圈弹完成确认、勾"不再提示"后再完成不弹、右滑删除弹删除确认。

- [ ] **Step 4：commit**

```bash
git add -A
git commit -m "feat: 首页 List 重构 + 右滑删除 + 完成/删除二次确认 + 纪念日入口"
```

---

## Phase 5 — 编辑功能 + 纪念日类型选择 + 建纪念日说明

**目标**：`ComposeSheet` 双模式（新建/编辑）；纪念日加类型三选并去掉单条 advance；首次选纪念日弹哲学说明；编辑态可删除。

### Task 5.1：`ComposeViewModel` 双模式 + category（TDD）

**Files:**
- Modify: `Niannian/Features/Compose/ComposeViewModel.swift`
- Modify: `NiannianTests/ComposeViewModelTests.swift`

- [ ] **Step 1：改测试（删 advance 用例，加 category/编辑用例）**

删除 `test_save_anniversary_advanceDays_persists` 与 `test_save_once_doesNotPersistAdvanceDays`（advance 不再由 Compose 设）。追加：

```swift
/// 纪念日保存 category。
func test_save_anniversary_persistsCategory() throws {
    vm.title = "妈妈生日"; vm.type = .anniversary; vm.category = .birthday; vm.dueDate = Date()
    try vm.save()
    XCTAssertEqual(try repo.all().first?.category, .birthday)
}

/// once 类型强制 category=other（即便 UI 设过）。
func test_save_once_forcesCategoryOther() throws {
    vm.title = "X"; vm.type = .once; vm.category = .wedding; vm.dueDate = Date()
    try vm.save()
    XCTAssertEqual(try repo.all().first?.category, .other)
}

/// 编辑模式：预填既有值，保存为更新而非新增。
func test_edit_updatesInPlace() throws {
    let r = try repo.create(title: "旧", type: .once, dueDate: Date(), calendarKind: .gregorian, notifyAdvanceDays: 0)
    let editVm = ComposeViewModel(repo: repo, editing: r)
    XCTAssertEqual(editVm.title, "旧")
    editVm.title = "新"
    try editVm.save()
    XCTAssertEqual(try repo.all().count, 1)
    XCTAssertEqual(try repo.all().first?.title, "新")
}

/// 编辑模式 delete 移除该条。
func test_edit_delete_removes() throws {
    let r = try repo.create(title: "X", type: .once, dueDate: Date(), calendarKind: .gregorian, notifyAdvanceDays: 0)
    let editVm = ComposeViewModel(repo: repo, editing: r)
    try editVm.delete()
    XCTAssertEqual(try repo.all().count, 0)
}
```

- [ ] **Step 2：跑测试确认失败**

Run: `xcodebuild ... test -only-testing:NiannianTests/ComposeViewModelTests`
Expected: 编译失败（无 `category` / `editing` / `delete`）

- [ ] **Step 3：重写 `ComposeViewModel`**

```swift
import Foundation
import Observation

enum ComposeError: Error { case emptyTitle }

/// 新建 / 编辑提醒的视图模型。editing 非 nil 时为编辑态（预填 + 原地更新）。
@MainActor
@Observable
final class ComposeViewModel {
    private let repo: ReminderRepository
    private let scheduler: NotificationScheduler?
    private let editing: Reminder?

    var title: String = ""
    var type: ReminderType = .once
    var dueDate: Date = Date().addingTimeInterval(3600)
    var calendarKind: CalendarKind = .gregorian
    var category: AnniversaryCategory = .birthday

    static let maxTitleLength = 30
    var isEditing: Bool { editing != nil }

    init(repo: ReminderRepository, scheduler: NotificationScheduler? = nil, editing: Reminder? = nil) {
        self.repo = repo
        self.scheduler = scheduler
        self.editing = editing
        if let e = editing {
            title = e.title; type = e.type; dueDate = e.dueDate
            calendarKind = e.calendarKind; category = e.category
        }
    }

    /// 新建或更新。once 类型强制 calendarKind=.gregorian、category=.other。
    /// notifyAdvanceDays 一律写 0（提前提醒已改全局设置）。
    func save() throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ComposeError.emptyTitle }
        let final = String(trimmed.prefix(Self.maxTitleLength))
        let kind: CalendarKind = type == .anniversary ? calendarKind : .gregorian
        let cat: AnniversaryCategory = type == .anniversary ? category : .other
        if let e = editing {
            try repo.update(e) { r in
                r.title = final; r.type = type; r.dueDate = dueDate
                r.calendarKind = kind; r.category = cat
            }
            if let scheduler { Task { await scheduler.schedule(e) } }
        } else {
            let r = try repo.create(title: final, type: type, dueDate: dueDate,
                                    calendarKind: kind, category: cat, notifyAdvanceDays: 0)
            if let scheduler { Task { await scheduler.schedule(r) } }
        }
    }

    /// 删除当前编辑的提醒（编辑态底部"删除"用）。无回收站。
    func delete() throws {
        guard let e = editing else { return }
        let id = e.id
        try repo.delete(e)
        if let scheduler { Task { await scheduler.cancel(reminderId: id) } }
    }
}
```

- [ ] **Step 4：跑测试确认通过**

Run: `xcodebuild ... test -only-testing:NiannianTests/ComposeViewModelTests`
Expected: PASS

- [ ] **Step 5：commit**

```bash
git add Niannian/Features/Compose/ComposeViewModel.swift NiannianTests/ComposeViewModelTests.swift
git commit -m "feat: ComposeViewModel 支持编辑态与纪念日 category"
```

### Task 5.2：`AnniversaryIntroSheet` 说明弹窗

**Files:**
- Create: `Niannian/Features/Compose/AnniversaryIntroSheet.swift`

- [ ] **Step 1：实现**

```swift
import SwiftUI

/// 首次建纪念日的哲学说明：不会被完成销毁 / 不占首页 / 提前规则。
struct AnniversaryIntroSheet: View {
    let advanceDays: Int
    let theme: ThemePalette
    let onConfirm: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "gift").font(.system(size: 40)).foregroundStyle(theme.primaryDeep).padding(.top, 28)
            Text("anniv_intro_title").font(.system(size: 20, weight: .bold))
            VStack(alignment: .leading, spacing: 14) {
                line("anniv_intro_p1")
                line("anniv_intro_p2")
                Text(String(format: String(localized: "anniv_intro_p3_fmt"), advanceDays))
                    .font(.system(size: 14)).foregroundStyle(ColorTokens.textSecondary).lineSpacing(3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            Spacer()
            Button(action: onConfirm) {
                Text("anniv_intro_ok").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(LinearGradient(colors: [theme.primary, theme.primaryDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 24).padding(.bottom, 24)
        }
        .background(ColorTokens.scaffold)
    }

    private func line(_ key: LocalizedStringKey) -> some View {
        Text(key).font(.system(size: 14)).foregroundStyle(ColorTokens.textSecondary).lineSpacing(3)
    }
}
```

- [ ] **Step 2：`make generate && make build`** → BUILD SUCCEEDED

- [ ] **Step 3：commit**

```bash
git add Niannian/Features/Compose/AnniversaryIntroSheet.swift project.yml Niannian.xcodeproj
git commit -m "feat: 建纪念日哲学说明弹窗 AnniversaryIntroSheet"
```

### Task 5.3：`ComposeSheet` 双模式 + 类型三选 + 删除按钮 + intro 接入

**Files:**
- Modify: `Niannian/Features/Compose/ComposeSheet.swift`（整体重写）

- [ ] **Step 1：重写 ComposeSheet**

```swift
import SwiftUI

/// 新建 / 编辑提醒底部 sheet。editing 非 nil 为编辑态（预填 + 可删除）。
struct ComposeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage(AppSettings.annivIntroSeenKey) private var annivIntroSeen: Bool = false
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @AppStorage(AppSettings.skipDeleteConfirmKey) private var skipDeleteConfirm: Bool = false

    @State private var vm: ComposeViewModel?
    @State private var titleHasError = false
    @State private var showingIntro = false
    @State private var showingDeleteConfirm = false
    @State private var dontAskAgain = false

    let editing: Reminder?
    init(editing: Reminder? = nil) { self.editing = editing }

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ZStack {
            ColorTokens.scaffold.ignoresSafeArea()
            VStack(spacing: 16) {
                Capsule().fill(Color.gray.opacity(0.3)).frame(width: 40, height: 5).padding(.top, 12)
                Text(editing == nil ? "compose_title" : "compose_title_edit")
                    .font(.system(size: 18, weight: .semibold)).padding(.bottom, 4)
                titleField
                typeSwitch
                dateSection
                if vm?.type == .anniversary {
                    categoryPicker
                    calendarSwitch
                }
                Spacer()
                cta
                if editing != nil { deleteButton }
            }
            deleteConfirmOverlay
        }
        .sheet(isPresented: $showingIntro) {
            AnniversaryIntroSheet(advanceDays: advanceDays, theme: theme,
                                  onConfirm: { annivIntroSeen = true; showingIntro = false })
                .presentationDetents([.medium])
        }
        .task {
            if vm == nil {
                let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
                vm = ComposeViewModel(repo: ReminderRepository(context: context), scheduler: scheduler, editing: editing)
            }
        }
    }

    @ViewBuilder private var titleField: some View {
        if let vm {
            TextField("compose_placeholder", text: Binding(
                get: { vm.title },
                set: { v in vm.title = v; if titleHasError && !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { titleHasError = false } }
            ))
            .font(.system(size: 17)).padding(.horizontal, 18).padding(.vertical, 16)
            .background(ColorTokens.card)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(titleHasError ? Color.red.opacity(0.6) : .clear, lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal, 24)
        }
    }

    @ViewBuilder private var typeSwitch: some View {
        if let vm {
            HStack(spacing: 4) {
                option(String(localized: "compose_type_once"), isOn: vm.type == .once) { vm.type = .once }
                option(String(localized: "compose_type_anniv"), isOn: vm.type == .anniversary) {
                    if !annivIntroSeen && editing == nil { showingIntro = true }
                    vm.type = .anniversary
                }
            }
            .padding(4).background(ColorTokens.card).clipShape(Capsule()).padding(.horizontal, 24)
        }
    }

    private func option(_ text: String, isOn: Bool, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Text(text).font(.system(size: 14, weight: .medium)).frame(maxWidth: .infinity).padding(.vertical, 10)
                .foregroundStyle(isOn ? .white : ColorTokens.textSecondary)
                .background(isOn ? theme.primary : .clear).clipShape(Capsule())
        }
    }

    @ViewBuilder private var dateSection: some View {
        if let vm {
            DatePicker("compose_when", selection: Binding(get: { vm.dueDate }, set: { vm.dueDate = $0 }),
                       displayedComponents: [.date, .hourAndMinute])
                .datePickerStyle(.compact).padding(.horizontal, 24)
        }
    }

    /// 纪念日类型三选：生日 / 结婚纪念日 / 其他，各 SF Symbol 图标。
    @ViewBuilder private var categoryPicker: some View {
        if let vm {
            HStack(spacing: 8) {
                ForEach(AnniversaryCategory.allCases, id: \.self) { c in
                    Button { vm.category = c } label: {
                        VStack(spacing: 6) {
                            Image(systemName: c.iconName).font(.system(size: 20))
                            Text(c.displayName).font(.system(size: 12))
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .foregroundStyle(vm.category == c ? theme.primaryDeep : ColorTokens.textSecondary)
                        .background(vm.category == c ? theme.primary.opacity(0.12) : ColorTokens.card)
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(vm.category == c ? theme.primary : .clear, lineWidth: 1.5))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    @ViewBuilder private var calendarSwitch: some View {
        if let vm {
            Picker("compose_calendar", selection: Binding(get: { vm.calendarKind }, set: { vm.calendarKind = $0 })) {
                Text("compose_calendar_gregorian").tag(CalendarKind.gregorian)
                Text("compose_calendar_lunar").tag(CalendarKind.lunar)
            }
            .pickerStyle(.segmented).padding(.horizontal, 24)
        }
    }

    private var cta: some View {
        Button(action: save) {
            Text(editing == nil ? "compose_cta" : "compose_cta_edit")
                .font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 16)
                .background(LinearGradient(colors: [theme.primary, theme.primaryDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(Capsule()).shadow(color: theme.primaryDeep.opacity(0.3), radius: 12, y: 6)
        }
        .padding(.horizontal, 24).padding(.bottom, editing == nil ? 24 : 8)
    }

    private var deleteButton: some View {
        Button {
            if skipDeleteConfirm { performDelete() } else { dontAskAgain = false; showingDeleteConfirm = true }
        } label: {
            Label("compose_delete", systemImage: "trash")
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(ColorTokens.danger)
        }
        .padding(.bottom, 20)
    }

    @ViewBuilder private var deleteConfirmOverlay: some View {
        if showingDeleteConfirm {
            ConfirmDialog(iconName: "trash", title: "confirm_delete_title", message: "confirm_delete_msg",
                          confirmText: "confirm_delete", isDestructive: true, theme: theme, dontAskAgain: $dontAskAgain,
                          onCancel: { showingDeleteConfirm = false },
                          onConfirm: { if dontAskAgain { skipDeleteConfirm = true }; performDelete() })
        }
    }

    private func save() {
        guard let vm else { return }
        do {
            try vm.save()
            Haptic.fire(.light); SoundPlayer.shared.play(.create)
            dismiss()
        } catch { titleHasError = true }
    }

    private func performDelete() {
        Haptic.fire(.soft); SoundPlayer.shared.play(.delete)
        try? vm?.delete(); dismiss()
    }
}
```

- [ ] **Step 2：`make build`** → BUILD SUCCEEDED

- [ ] **Step 3：手动验证**：新建一次性/纪念日（首次切纪念日弹说明）；点首页卡片进编辑预填；编辑改标题保存；编辑删除弹确认。

- [ ] **Step 4：commit**

```bash
git add Niannian/Features/Compose/ComposeSheet.swift
git commit -m "feat: ComposeSheet 双模式 + 纪念日类型三选 + 删除 + 说明弹窗接入"
```

---

## Phase 6 — 纪念日列表页 + 全局提前提醒设置子页

**目标**：首页纪念日入口进入的二级列表（全部纪念日，点开编辑、左滑删除、顶部新增）；设置里"提前提醒"子页。

### Task 6.1：`AnniversaryListView`

**Files:**
- Create/Replace: `Niannian/Features/Anniversary/AnniversaryListView.swift`（替换 Phase 4 的空壳）

- [ ] **Step 1：实现**

```swift
import SwiftUI
import SwiftData

/// 纪念日列表二级页：展示全部纪念日（首页只露临近）。点开编辑，左滑删除，顶部新增。
struct AnniversaryListView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Reminder> { $0.typeRaw == "anniversary" }, sort: \Reminder.dueDate)
    private var anniversaries: [Reminder]
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @AppStorage(AppSettings.skipDeleteConfirmKey) private var skipDeleteConfirm: Bool = false
    @State private var showingCompose = false
    @State private var editing: Reminder?
    @State private var pendingDelete: Reminder?
    @State private var dontAskAgain = false

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }
    private let calc = NextOccurrenceCalculator(converter: LunarConverter())

    var body: some View {
        ZStack {
            ColorTokens.scaffold.ignoresSafeArea()
            if anniversaries.isEmpty { emptyState } else { list }
            deleteOverlay
        }
        .navigationTitle(Text("anniv_list_title"))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingCompose = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showingCompose) { ComposeSheet().presentationDetents([.medium, .large]) }
        .sheet(item: $editing) { r in ComposeSheet(editing: r).presentationDetents([.medium, .large]) }
    }

    private var list: some View {
        List {
            ForEach(anniversaries) { r in
                let next = calc.next(after: Date(), dueDate: r.dueDate, type: .anniversary, calendarKind: r.calendarKind) ?? r.dueDate
                let days = DaysUntil.days(from: Date(), to: next)
                AnniversaryRow(reminder: r, nextOccurrence: next, daysUntil: days, isNear: days <= advanceDays, theme: theme)
                    .contentShape(Rectangle())
                    .onTapGesture { editing = r }
                    .listRowBackground(Color.clear).listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) { requestDelete(r) } label: { Label("confirm_delete", systemImage: "trash") }
                    }
            }
        }
        .listStyle(.plain).scrollContentBackground(.hidden)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "gift").font(.system(size: 52, weight: .light)).foregroundStyle(theme.primaryDeep)
            Text("anniv_list_empty").font(.system(size: 15)).foregroundStyle(ColorTokens.textSecondary)
        }
    }

    @ViewBuilder private var deleteOverlay: some View {
        if let r = pendingDelete {
            ConfirmDialog(iconName: "trash", title: "confirm_delete_title", message: "confirm_delete_msg",
                          confirmText: "confirm_delete", isDestructive: true, theme: theme, dontAskAgain: $dontAskAgain,
                          onCancel: { pendingDelete = nil },
                          onConfirm: { if dontAskAgain { skipDeleteConfirm = true }; commitDelete(r) })
        }
    }

    private func requestDelete(_ r: Reminder) {
        if skipDeleteConfirm { commitDelete(r) } else { dontAskAgain = false; pendingDelete = r }
    }
    /// 硬删除 + 取消通知。无回收站。
    private func commitDelete(_ r: Reminder) {
        pendingDelete = nil
        Haptic.fire(.soft); SoundPlayer.shared.play(.delete)
        let id = r.id
        try? ReminderRepository(context: context).delete(r)
        Task { await NotificationScheduler(calculator: calc).cancel(reminderId: id) }
    }
}
```

- [ ] **Step 2：`make generate && make build`** → BUILD SUCCEEDED

- [ ] **Step 3：手动验证**：首页右上礼物图标进列表；显示三类纪念日图标；点开编辑；左滑删除弹确认；顶部 + 新建。

- [ ] **Step 4：commit**

```bash
git add Niannian/Features/Anniversary/AnniversaryListView.swift project.yml Niannian.xcodeproj
git commit -m "feat: 纪念日列表页（编辑/左滑删除/新增）"
```

### Task 6.2：`AnnivAdvanceView` 提前提醒设置子页

**Files:**
- Create: `Niannian/Features/Settings/AnnivAdvanceView.swift`

- [ ] **Step 1：实现**

```swift
import SwiftUI

/// 纪念日提前提醒设置（全局统一）。30 天 = 到期前每天提醒。
struct AnnivAdvanceView: View {
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Text("anniv_advance_intro")
                    .font(.system(size: 13)).foregroundStyle(ColorTokens.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 28).padding(.top, 12).padding(.bottom, 4)
                ForEach(AppSettings.advanceOptions, id: \.self) { d in
                    Button { advanceDays = d } label: { row(d) }.buttonStyle(.plain)
                }
            }
            .padding(.vertical, 12)
        }
        .background(ColorTokens.scaffold)
        .navigationTitle(Text("anniv_advance_title"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ d: Int) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label(d)).font(.system(size: 15)).foregroundStyle(ColorTokens.textPrimary)
                if d == 30 {
                    Text("anniv_advance_daily_note").font(.system(size: 12)).foregroundStyle(ColorTokens.textDisabled)
                }
            }
            Spacer()
            if advanceDays == d {
                Image(systemName: "checkmark").foregroundStyle(theme.primaryDeep).font(.system(size: 14, weight: .semibold))
            }
        }
        .padding(18).background(ColorTokens.card).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal, 16)
    }

    private func label(_ d: Int) -> String {
        d == 0 ? String(localized: "anniv_advance_sameday")
               : String(format: String(localized: "anniv_advance_days_fmt"), d)
    }
}
```

- [ ] **Step 2：`make generate && make build`** → BUILD SUCCEEDED

- [ ] **Step 3：commit**

```bash
git add Niannian/Features/Settings/AnnivAdvanceView.swift project.yml Niannian.xcodeproj
git commit -m "feat: 纪念日提前提醒设置子页"
```

---

## Phase 7 — 通知调度：全局提前 / 每天提醒

**目标**：纪念日按全局 `advanceDays` 调提前通知；30 天为每天提醒。提取可单测的纯函数。

### Task 7.1：`advanceDates` 纯函数（TDD）+ 接入 `schedule`

**Files:**
- Modify: `Niannian/Core/Notifications/NotificationScheduler.swift`
- Test: `NiannianTests/NotificationSchedulerTests.swift`

- [ ] **Step 1：写失败测试**

```swift
// NiannianTests/NotificationSchedulerTests.swift
import XCTest
@testable import Niannian

/// 校验纪念日提前提醒触发日期的计算（纯函数，与系统通知无关）。
@MainActor
final class NotificationSchedulerTests: XCTestCase {
    private func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: day, hour: 9))!
    }

    func test_advance_zero_returnsEmpty() {
        XCTAssertTrue(NotificationScheduler.advanceDates(next: d(2026, 6, 10), advanceDays: 0, now: d(2026, 6, 1)).isEmpty)
    }

    func test_advance_seven_singleDateSevenDaysBefore() {
        let r = NotificationScheduler.advanceDates(next: d(2026, 6, 10), advanceDays: 7, now: d(2026, 6, 1))
        XCTAssertEqual(r.count, 1)
        XCTAssertEqual(Calendar(identifier: .gregorian).component(.day, from: r[0]), 3)
    }

    func test_advance_pastDate_filteredOut() {
        // 提前点已早于 now → 不排
        let r = NotificationScheduler.advanceDates(next: d(2026, 6, 2), advanceDays: 7, now: d(2026, 6, 1))
        XCTAssertTrue(r.isEmpty)
    }

    func test_advance_thirty_dailyUpToThirty() {
        let r = NotificationScheduler.advanceDates(next: d(2026, 7, 10), advanceDays: 30, now: d(2026, 6, 1))
        XCTAssertEqual(r.count, 30)   // 到期前 30 天每天一条
    }
}
```

- [ ] **Step 2：跑测试确认失败**

Run: `make generate && xcodebuild ... test -only-testing:NiannianTests/NotificationSchedulerTests`
Expected: `advanceDates` 未定义

- [ ] **Step 3：实现纯函数 + 改 `schedule` 读全局 advanceDays**

在 `NotificationScheduler` 内加：

```swift
    /// 计算纪念日提前提醒的触发日期。
    /// - advanceDays == 0：不提前（仅当天主提醒）
    /// - 1..<30：到期前 advanceDays 天一条
    /// - >=30：到期前 30 天起每天一条
    /// 早于 now 的点自动过滤。
    static func advanceDates(next: Date, advanceDays: Int, now: Date) -> [Date] {
        guard advanceDays > 0 else { return [] }
        let cal = Calendar(identifier: .gregorian)
        if advanceDays >= 30 {
            return (1...30).compactMap { cal.date(byAdding: .day, value: -$0, to: next) }.filter { $0 > now }
        }
        if let dDate = cal.date(byAdding: .day, value: -advanceDays, to: next), dDate > now { return [dDate] }
        return []
    }

    /// 读全局提前天数（未设过用默认 7）。
    private static func globalAdvanceDays() -> Int {
        UserDefaults.standard.object(forKey: AppSettings.annivAdvanceDaysKey) == nil
            ? AppSettings.defaultAdvanceDays
            : UserDefaults.standard.integer(forKey: AppSettings.annivAdvanceDaysKey)
    }
```

改 `schedule` 中"提前 N 天"那段（替换原 `r.notifyAdvanceDays` 逻辑）：

```swift
        // 纪念日：按全局提前设置排提前提醒（每条独立 identifier 后缀，便于取消）
        if r.type == .anniversary {
            let dates = Self.advanceDates(next: next, advanceDays: Self.globalAdvanceDays(), now: Date())
            for (i, date) in dates.enumerated() {
                await scheduleSingle(
                    at: date, reminderId: r.id, title: r.title,
                    body: String(localized: "notif_advance_body"),
                    identifierSuffix: "advance-\(i)"
                )
            }
        }
```

> 注：iOS 单 app 待定通知上限 64。多个纪念日 ×30 天可能触顶——本版接受该限制；若后续需要，可改为"只为最近 N 个纪念日排每日提醒"。在 `schedule` 上方加该注释。

- [ ] **Step 4：跑测试确认通过**

Run: `xcodebuild ... test -only-testing:NiannianTests/NotificationSchedulerTests`
Expected: PASS

- [ ] **Step 5：commit**

```bash
git add Niannian/Core/Notifications/NotificationScheduler.swift NiannianTests/NotificationSchedulerTests.swift project.yml Niannian.xcodeproj
git commit -m "feat: 纪念日提前提醒按全局设置（含 30 天每天提醒）"
```

### Task 7.2：改 advanceDays 后重排所有通知

**Files:**
- Modify: `Niannian/Features/Settings/AnnivAdvanceView.swift`
- Modify: `Niannian/NiannianApp.swift`

- [ ] **Step 1：`AnnivAdvanceView` 改值后重排**

给 `AnnivAdvanceView` 注入 context 并在 `advanceDays` 变化时重排全部通知：

```swift
    @Environment(\.modelContext) private var context
```

在 `ScrollView { ... }` 后加：

```swift
        .onChange(of: advanceDays) {
            let repo = ReminderRepository(context: context)
            Task {
                let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
                if let all = try? repo.all() { await scheduler.rescheduleAll(reminders: all) }
            }
        }
```

- [ ] **Step 2：`NiannianApp` 启动时按当前设置重排一次**

`NiannianApp` 当前不重排。为让"换机/改设置后"通知一致，在 `ContentView().onAppear` 或 `.task` 内重排。给 `ContentView` 注入并在出现时重排（避免与 @main init 拿不到 context 的问题）。在 `Niannian/ContentView.swift` 的 `HomeView().task { ... }` 内追加重排（HomeView 已有 context 与 @Query）。在 `HomeView.body` 的 `NavigationStack { ... }.task { await rescheduleAllIfNeeded() }`，实现：

```swift
    private func rescheduleAllIfNeeded() async {
        let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        await scheduler.rescheduleAll(reminders: reminders)
    }
```

- [ ] **Step 3：`make build`** → BUILD SUCCEEDED

- [ ] **Step 4：commit**

```bash
git add Niannian/Features/Settings/AnnivAdvanceView.swift Niannian/Features/Home/HomeView.swift
git commit -m "feat: 提前天数变更 / 启动时重排纪念日通知"
```

---

## Phase 8 — 解锁成功 · 付费墙/设置清理 · i18n · 全量回归

### Task 8.1：`UnlockSuccessView` + Paywall 接入 + 去"全部音效"

**Files:**
- Create: `Niannian/Features/Paywall/UnlockSuccessView.swift`
- Modify: `Niannian/Features/Paywall/PaywallView.swift`

- [ ] **Step 1：实现 `UnlockSuccessView`**

```swift
import SwiftUI

/// 购买解锁成功的庆祝反馈屏：success 震 + 解锁音 + 庆祝色调。
struct UnlockSuccessView: View {
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    let onDone: () -> Void
    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ZStack {
            LinearGradient(colors: [ColorTokens.success.opacity(0.3), ColorTokens.scaffold],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 16) {
                Spacer()
                Image(systemName: "checkmark.circle.fill").font(.system(size: 80)).foregroundStyle(ColorTokens.success)
                Text("unlock_success_title").font(.system(size: 24, weight: .bold))
                Text("unlock_success_subtitle").font(.system(size: 14))
                    .foregroundStyle(ColorTokens.textSecondary).multilineTextAlignment(.center).padding(.horizontal, 40)
                Spacer()
                Button(action: onDone) {
                    Text("unlock_success_cta").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(LinearGradient(colors: [theme.primary, theme.primaryDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            }
        }
        .onAppear { Haptic.fire(.success); SoundPlayer.shared.play(.unlock) }
    }
}
```

- [ ] **Step 2：改 `PaywallView`**

(a) 删除"全部音效"那行 `feature(...)`（保留 themes/updates/privacy 三项）。
(b) 加 `@State private var showingSuccess = false`，`tap()` 成功分支把 `dismiss()` 换成 `showingSuccess = true`：

```swift
        if ok {
            showingSuccess = true
        } else {
            purchaseFailed = true
        }
```

(c) `body` 的 `ZStack { ... }` 末尾加：

```swift
        .fullScreenCover(isPresented: $showingSuccess) {
            UnlockSuccessView(onDone: { showingSuccess = false; dismiss() })
        }
```

- [ ] **Step 3：`make generate && make build`** → BUILD SUCCEEDED

- [ ] **Step 4：commit**

```bash
git add Niannian/Features/Paywall/UnlockSuccessView.swift Niannian/Features/Paywall/PaywallView.swift project.yml Niannian.xcodeproj
git commit -m "feat: 解锁成功反馈屏 + 付费墙去掉全部音效权益"
```

### Task 8.2：`SettingsView` 去音效 + 加"纪念日 提前提醒" + 分组改名

**Files:**
- Modify: `Niannian/Features/Settings/SettingsView.swift`

- [ ] **Step 1：删音效相关 + 改 body**

删除 `@AppStorage("settings.sound") ...` 行；加 `@AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays`。把 `var body` 的 `VStack` 内容替换为：

```swift
                section("settings_section_haptic") {
                    toggleRow(icon: "iphone.radiowaves.left.and.right",
                              title: String(localized: "settings_haptic"), isOn: $hapticEnabled)
                }
                section("settings_section_anniv") {
                    NavigationLink { AnnivAdvanceView() } label: {
                        row(icon: "calendar", title: String(localized: "settings_anniv_advance"), value: advanceValueText)
                    }
                }
                section("settings_section_appearance") {
                    NavigationLink { ThemePickerView(selected: $themeRaw) } label: {
                        row(icon: "paintpalette", title: String(localized: "settings_theme"), value: ThemePalette(rawValue: themeRaw)?.displayName)
                    }
                    Button(action: openLanguageSettings) {
                        row(icon: "globe", title: String(localized: "settings_language"), value: currentLanguageDisplayName)
                    }.buttonStyle(.plain)
                }
                if shouldShowLunarSection {
                    section("settings_section_lunar") {
                        toggleRow(icon: "moon.stars", title: String(localized: "settings_show_lunar"), isOn: $showLunar)
                    }
                }
                section("settings_section_backup") {
                    NavigationLink { ExportImportView() } label: {
                        row(icon: "square.and.arrow.up", title: String(localized: "settings_export_import"), value: nil)
                    }
                }
                section("settings_section_brand") {
                    NavigationLink { PaywallView() } label: {
                        row(icon: "lock.open", title: String(localized: "settings_unlock_title"),
                            value: Entitlements.shared.isLifetimeUnlocked ? String(localized: "settings_unlocked") : String(localized: "settings_unlock_price"))
                    }
                    NavigationLink { AboutView() } label: {
                        row(icon: "info.circle", title: String(localized: "settings_about"), value: nil)
                    }
                }
```

在类型内加计算属性：

```swift
    /// 设置行右侧显示当前提前提醒档位。
    private var advanceValueText: String {
        advanceDays == 0 ? String(localized: "anniv_advance_sameday")
                         : String(format: String(localized: "anniv_advance_days_fmt"), advanceDays)
    }
```

- [ ] **Step 2：`make build`** → BUILD SUCCEEDED（确认无 `SoundIdentifier`/`SoundPickerView` 残留引用）

- [ ] **Step 3：commit**

```bash
git add Niannian/Features/Settings/SettingsView.swift
git commit -m "feat: 设置去音效项 + 加纪念日提前提醒入口 + 分组改名"
```

### Task 8.3：补全 i18n 字符串

**Files:**
- Modify: `Niannian/Resources/Localizable.xcstrings`

- [ ] **Step 1：按现有条目格式，给下表每个 key 加 `zh-Hans` 与 `en` 两种 localization**

参照文件里已有 key 的 JSON 结构（`"key": { "localizations": { "zh-Hans": { "stringUnit": { "state": "translated", "value": "..." } }, "en": { ... } } }`）逐条加入：

| key | zh-Hans | en |
|---|---|---|
| `anniv_cat_birthday` | 生日 | Birthday |
| `anniv_cat_wedding` | 结婚纪念日 | Anniversary |
| `anniv_cat_other` | 其他 | Other |
| `confirm_dont_ask` | 以后不再提示 | Don't ask again |
| `confirm_cancel` | 取消 | Cancel |
| `confirm_complete_title` | 完成这件事？ | Complete this? |
| `confirm_complete_msg` | 完成后它会立刻消失，没有已完成列表，也无法找回。 | Once done it's gone — no completed list, no undo. |
| `confirm_complete_ok` | 完成 | Complete |
| `confirm_delete_title` | 删除这件事？ | Delete this? |
| `confirm_delete_msg` | 删除后不可恢复——放下了，就不再回来。 | This can't be undone — once let go, it's gone. |
| `confirm_delete` | 删除 | Delete |
| `reminder_anniv_soon` | 将至 | Soon |
| `compose_title_edit` | 编辑提醒 | Edit reminder |
| `compose_cta_edit` | 保存修改 | Save |
| `compose_delete` | 删除这条 | Delete |
| `anniv_intro_title` | 关于纪念日 | About anniversaries |
| `anniv_intro_p1` | 纪念日不会被「完成」销毁，会年年为你记着。 | Anniversaries are never completed away — they return every year. |
| `anniv_intro_p2` | 平时不占首页，只在临近时自动出现并提醒。 | They stay off your home until they're near. |
| `anniv_intro_p3_fmt` | 到来前 %d 天开始提醒，可在设置里调整（最长 30 天，每天提醒）。 | Reminders begin %d days ahead — adjustable in Settings (up to 30 days, daily). |
| `anniv_intro_ok` | 我知道了 | Got it |
| `anniv_list_title` | 纪念日 | Anniversaries |
| `anniv_list_empty` | 还没有纪念日 | No anniversaries yet |
| `anniv_advance_title` | 提前提醒 | Advance reminder |
| `anniv_advance_intro` | 纪念日到来前多久开始在首页展示并提醒（对所有纪念日统一生效）。 | How early anniversaries appear and remind you (applies to all). |
| `anniv_advance_sameday` | 当天才提醒 | On the day |
| `anniv_advance_days_fmt` | 提前 %d 天 | %d days before |
| `anniv_advance_daily_note` | 到期前 30 天起，每天提醒 | Daily for the final 30 days |
| `unlock_success_title` | 已解锁 | Unlocked |
| `unlock_success_subtitle` | 谢谢你的支持，念念会一直陪着你。 | Thank you — Niannian is yours for good. |
| `unlock_success_cta` | 开始使用 | Start |
| `settings_section_haptic` | 触感 | Feedback |
| `settings_section_anniv` | 纪念日 | Anniversary |
| `settings_anniv_advance` | 提前提醒 | Advance reminder |

> `%d` 占位的 key（`anniv_intro_p3_fmt` / `anniv_advance_days_fmt`）在 xcstrings 中需用 `String(format:)`，已在视图侧如此调用。

- [ ] **Step 2：`make build`**，模拟器切中/英文各跑一次确认无显示为 key 的漏翻 → commit

```bash
git add Niannian/Resources/Localizable.xcstrings
git commit -m "i18n: 补全本轮新增字符串（中英）"
```

### Task 8.4：全量回归

- [ ] **Step 1：全量测试**

Run: `xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 16' test`
Expected: 全绿（含 LunarConverter/NextOccurrence/ReminderRepository/HomeViewModel/ComposeViewModel/AppSound/AnniversaryCategory/NotificationScheduler/Trial/Backup/DaysUntil）

- [ ] **Step 2：手动回归清单**（模拟器）
  - 新建一次性 → 保存有音/震/飞入；首页可见
  - 点卡片编辑 → 改标题保存；编辑内删除弹确认
  - 勾完成 → 弹完成确认；勾"不再提示"后再完成不弹；完成消散 + toast
  - 右滑一次性 → 删除确认（独立"不再提示"）
  - 首次选「纪念日」→ 弹说明；建生日(农历)/结婚/其他三类，图标正确
  - 首页只显示 ≤ 提前天数的纪念日且 glow"将至"；其余在纪念日列表
  - 纪念日列表：编辑、左滑删除、新增
  - 设置 → 提前提醒改 30 天 → 通知重排（不崩）；改主题/语言/农历仍正常
  - 付费墙无"全部音效"；购买成功 → 解锁成功屏（庆祝音/success 震）
  - 设置无音效项

- [ ] **Step 3：最终 commit（若手动回归有零碎修正）**

```bash
git add -A && git commit -m "fix: 回归修正"
```

---

## 计划自检

**1. Spec（原型 v3）覆盖**
| 原型/需求 | 落点 |
|---|---|
| 纪念日删除 + 修改 | Task 5.1/5.3（编辑+删除）· 6.1（列表左滑删除） |
| 一次性右滑删除 + 二次确认 + 不再提示 | Task 4.4 · 3.2（ConfirmDialog） |
| 完成也二次确认 + 不再提示 | Task 4.4（`requestComplete`/`skipCompleteConfirm`） |
| 纪念日列表页（首页入口） | Task 4.4（入口）· 6.1（列表） |
| 首页默认不展示纪念日 / 仅临近 + glow | Task 4.1（过滤）· 4.2（glow/将至） |
| 全局提前提醒（含 30 天每天） | Task 6.2（设置）· 7.1（调度） |
| 建纪念日说明弹窗 | Task 5.2 · 5.3（接入） |
| 纪念日类型 + 图标 | Task 1.1/1.2 · 4.2 · 5.3 |
| 编辑（点卡片打开） | Task 4.4（入口）· 5.1/5.3 |
| 音效内置（完成/新建/删除/纪念日/解锁） | Task 2.1/2.2 · 各视图接入 |
| 音效跟随系统静音 / 无设置项 | Task 2.1（ambient）· 8.2 |
| 解锁成功反馈 | Task 8.1 |
| 付费墙去全部音效 | Task 8.1 |

**2. Placeholder 扫描**：无"TODO/TBD/类似上文"；逻辑 Task 均含完整测试与实现代码；视图 Task 含完整文件代码。`ComposeSheet(editing:)`/`AnniversaryListView` 的前后依赖已在 Task 4.4 注明"先建占位、Phase 5/6 填充"。

**3. 类型/签名一致性**：
- `ReminderRepository.create(... category: ... notifyAdvanceDays: ...)` 在 1.2 定义，5.1 调用一致。
- `HomeViewModel.group(_, now:, advanceDays:, calculator:)` 在 4.1 定义，4.4/HomeView 调用一致。
- `AnniversaryRow(reminder:nextOccurrence:daysUntil:isNear:theme:)` 在 4.2 定义，4.4/6.1 调用一致。
- `ConfirmDialog(iconName:title:message:confirmText:isDestructive:theme:dontAskAgain:onCancel:onConfirm:)` 在 3.2 定义，4.4/5.3/6.1 调用一致。
- `SoundPlayer.play(_:AppSound)` 在 2.1 定义，全视图统一用 `.complete/.create/.delete/.unlock`。
- `NotificationScheduler.advanceDates(next:advanceDays:now:)` 在 7.1 定义并被 `schedule` 调用。

**4. 哲学红线复核**：全程无 `completedAt/isCompleted/archived` 字段、无回收站/撤销/已完成列表/统计；删除与完成均走 `ReminderRepository.delete` 硬删除；二次确认只是可关闭的提示，不改"删除即销毁"。装饰（🎂/花瓣）仍仅 `isDecorative` 主题；新视图全部 token 化 + SF Symbols。

---

## 执行交接

**计划已保存到 `docs/superpowers/plans/2026-05-30-anniversary-feedback-edit.md`。两种执行方式：**

**1. Subagent-Driven（推荐，契合 CLAUDE.md「agent team 优先」）** —— 每个 Task 派新 subagent 实现，Task 间两段式 review，快速迭代。

**2. Inline Execution** —— 本会话内按 Phase 批量执行，阶段 checkpoint review。

**选哪种？**
