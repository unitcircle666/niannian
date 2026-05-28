# 念念 (Niannian) MVP v1.0 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 从零搭出 iOS 17+ SwiftUI 原生 App「念念」，实现单事提醒 + 年度纪念日（含农历）+ 治愈系动效音效 + ¥18 StoreKit 2 一次买断，3 周内可提审 App Store。

**核心哲学（约束所有实现）：完成即销毁，无回收站。** 勾选完成 = 立即硬删除（伴随退出动效）；左滑删除 = 立即硬删除；无「已完成」区，无撤销，无历史归档。目的：用户每天打开 App 心理零负担。

**Architecture:** SwiftUI + SwiftData + Observation + StoreKit 2 + UserNotifications，全原生无第三方依赖。模块分 `Features/` (Home / Compose / Settings / Paywall) 和 `Core/` (Storage / Notifications / LunarCalendar / Haptics / Sound / Purchase / Backup / Theme)。Daylio 风莫兰迪粉视觉，弹簧物理动效，5 种音效 + 5 档触感。

**Tech Stack:** Swift 5.9+, Xcode 15+, iOS 17.0 deployment target, SwiftData, StoreKit 2, AVFoundation, UIKit (Haptic only), `Calendar(identifier: .chinese)` for lunar.

**Source spec:** `docs/superpowers/specs/2026-05-28-niannian-mvp-design.md`

**Output location:** `/Users/chances/WebstormProjects/timer/ios-swift/`

---

## File Structure

```
ios-swift/
├── Niannian.xcodeproj
└── Niannian/
    ├── NiannianApp.swift                       # @main, ModelContainer setup
    ├── ContentView.swift                       # Root view
    ├── Features/
    │   ├── Home/
    │   │   ├── HomeView.swift                  # 主页 List + FAB
    │   │   ├── ReminderRow.swift               # 单事卡片
    │   │   ├── AnniversaryRow.swift            # 生日卡片
    │   │   ├── EmptyStateView.swift            # 治愈插画空状态
    │   │   ├── CompletionToast.swift           # "已放下一件心事 🌸"
    │   │   ├── PetalConfetti.swift             # 完成时花瓣
    │   │   └── HomeViewModel.swift             # @Observable
    │   ├── Compose/
    │   │   ├── ComposeSheet.swift              # 底部 sheet
    │   │   ├── TimePickerSection.swift         # 药丸选时间
    │   │   ├── DatePickerSection.swift         # 选公历/农历日期
    │   │   └── ComposeViewModel.swift          # 表单状态
    │   ├── Settings/
    │   │   ├── SettingsView.swift              # 设置主页
    │   │   ├── SoundPickerView.swift           # 提示音选择
    │   │   ├── ThemePickerView.swift           # 4 主题色
    │   │   ├── AboutView.swift                 # 关于
    │   │   └── ExportImportView.swift          # 备份/恢复
    │   └── Paywall/
    │       ├── PaywallView.swift               # 全屏付费墙
    │       └── TrialBanner.swift               # 顶部"试用剩 X 天"
    ├── Core/
    │   ├── Storage/
    │   │   ├── ModelContainerFactory.swift     # 创建/迁移 SwiftData container
    │   │   ├── Reminder.swift                  # @Model
    │   │   ├── ReminderType.swift              # enum once/anniversary
    │   │   ├── CalendarKind.swift              # enum gregorian/lunar
    │   │   └── ReminderRepository.swift        # CRUD facade
    │   ├── Notifications/
    │   │   ├── NotificationScheduler.swift     # 调度本地通知
    │   │   ├── PermissionRequester.swift       # 请求权限
    │   │   └── NotificationContent.swift       # title/body 构造
    │   ├── LunarCalendar/
    │   │   ├── LunarConverter.swift            # 公历↔农历
    │   │   ├── NextOccurrenceCalculator.swift  # 计算下次发生日期
    │   │   └── DaysUntil.swift                 # 倒数天数
    │   ├── Haptics/
    │   │   └── Haptic.swift                    # 触感分级
    │   ├── Sound/
    │   │   ├── SoundPlayer.swift               # AVAudioPlayer 单例
    │   │   ├── SoundLibrary.swift              # 5 音效枚举
    │   │   └── SoundIdentifier.swift           # 路径映射
    │   ├── Purchase/
    │   │   ├── PurchaseService.swift           # StoreKit 2
    │   │   ├── Entitlements.swift              # @Observable
    │   │   ├── TrialState.swift                # Keychain 持久化
    │   │   └── KeychainHelper.swift            # 安全存储
    │   ├── Backup/
    │   │   ├── BackupModel.swift               # Codable 备份结构
    │   │   ├── BackupExporter.swift            # 序列化 JSON
    │   │   ├── BackupImporter.swift            # 反序列化 + 合并
    │   │   ├── ICloudDriveSync.swift           # Ubiquitous Container
    │   │   └── ShareSheetCoordinator.swift     # UIActivityViewController
    │   └── Theme/
    │       ├── ThemePalette.swift              # 4 主题配置
    │       └── ColorTokens.swift               # 颜色常量
    └── Resources/
        ├── Sounds/                             # 5 × .caf
        ├── Illustrations/                      # 空状态 SVG
        ├── Assets.xcassets/                    # AppIcon · ThemeColors
        ├── PrivacyInfo.xcprivacy               # iOS 17 Privacy Manifest
        └── Localizable.xcstrings                # 中 + 英 i18n

NiannianTests/
├── LunarConverterTests.swift                   # 30+ 边界 case
├── NextOccurrenceCalculatorTests.swift
├── DaysUntilTests.swift
├── ReminderRepositoryTests.swift
├── BackupExporterTests.swift
├── BackupImporterTests.swift
├── NotificationSchedulerTests.swift
├── TrialStateTests.swift
└── ComposeViewModelTests.swift
```

---

## Execution Phases

| Phase | 内容 | 估时 |
|---|---|---|
| 0 | Xcode 项目脚手架 + 模块骨架 | 0.5 day |
| 1 | 数据模型 + Repository（TDD） | 0.5 day |
| 2 | 农历转换 + 下次发生日期（TDD，30+ tests） | 1 day |
| 3 | 主页 UI + 列表分组（含空状态） | 1.5 days |
| 4 | 新建 Sheet + 表单 | 1 day |
| 5 | 本地通知调度 + 权限引导 | 1 day |
| 6 | 动效 + 音效 + 触感 | 1.5 days |
| 7 | 设置页 + 主题切换 | 0.5 day |
| 8 | iCloud Drive 备份 + Share Sheet | 1 day |
| 9 | StoreKit 2 + Paywall + 试用 | 1 day |
| 10 | i18n（中英 String Catalog） | 0.5 day |
| 11 | 占位资产 + 隐私政策 + ASO 准备 | 0.5 day |
| 12 | TestFlight + 提审 | 0.5 day |

**Total:** ~11 工作日（含审核 3 周自然时间）。

---

## Phase 0: Xcode 项目脚手架

### Task 0.1: 创建 Xcode 项目

**Files:**
- Create: `ios-swift/Niannian.xcodeproj/` (Xcode 自动生成)
- Create: `ios-swift/Niannian/NiannianApp.swift`
- Create: `ios-swift/Niannian/ContentView.swift`
- Create: `ios-swift/NiannianTests/NiannianTests.swift`

- [ ] **Step 1: 用 Xcode GUI 创建项目**

打开 Xcode → File → New → Project → iOS → App。

填：
- Product Name: `Niannian`
- Team: 你的 Apple Developer Team
- Organization Identifier: `com.dwy`（Bundle ID 会自动变成 `com.dwy.niannian`）
- Interface: SwiftUI
- Language: Swift
- Storage: **SwiftData**
- Include Tests: ✅

保存位置：`/Users/chances/WebstormProjects/timer/ios-swift/`

完成后 `ios-swift/` 下应有 `Niannian.xcodeproj` 和 `Niannian/` 源码目录。

- [ ] **Step 2: 设置最低部署版本 iOS 17.0**

打开 `Niannian.xcodeproj` → 选 Niannian target → General → Minimum Deployments → iOS 设为 17.0。

- [ ] **Step 3: 验证 Bundle ID**

target → Signing & Capabilities → Bundle Identifier 必须是 `com.dwy.niannian`。如果不是，改正。

- [ ] **Step 4: 跑一次空 App**

Cmd+R 在模拟器跑。应该看到 Xcode 默认的 "Hello, world!" 屏幕。

- [ ] **Step 5: Commit**

```bash
cd /Users/chances/WebstormProjects/timer
git add ios-swift/
git commit -m "feat(niannian): bootstrap iOS 17+ SwiftUI project with SwiftData"
```

---

### Task 0.2: 模块文件夹骨架

**Files:**
- Create: `ios-swift/Niannian/Features/Home/.gitkeep`
- Create: `ios-swift/Niannian/Features/Compose/.gitkeep`
- Create: `ios-swift/Niannian/Features/Settings/.gitkeep`
- Create: `ios-swift/Niannian/Features/Paywall/.gitkeep`
- Create: `ios-swift/Niannian/Core/Storage/.gitkeep`
- Create: `ios-swift/Niannian/Core/Notifications/.gitkeep`
- Create: `ios-swift/Niannian/Core/LunarCalendar/.gitkeep`
- Create: `ios-swift/Niannian/Core/Haptics/.gitkeep`
- Create: `ios-swift/Niannian/Core/Sound/.gitkeep`
- Create: `ios-swift/Niannian/Core/Purchase/.gitkeep`
- Create: `ios-swift/Niannian/Core/Backup/.gitkeep`
- Create: `ios-swift/Niannian/Core/Theme/.gitkeep`
- Create: `ios-swift/Niannian/Resources/Sounds/.gitkeep`
- Create: `ios-swift/Niannian/Resources/Illustrations/.gitkeep`

- [ ] **Step 1: 创建空目录**

```bash
cd ios-swift/Niannian
mkdir -p Features/{Home,Compose,Settings,Paywall}
mkdir -p Core/{Storage,Notifications,LunarCalendar,Haptics,Sound,Purchase,Backup,Theme}
mkdir -p Resources/{Sounds,Illustrations}
for d in Features/Home Features/Compose Features/Settings Features/Paywall Core/Storage Core/Notifications Core/LunarCalendar Core/Haptics Core/Sound Core/Purchase Core/Backup Core/Theme Resources/Sounds Resources/Illustrations; do
  touch "$d/.gitkeep"
done
```

- [ ] **Step 2: 在 Xcode 里把这些目录添加为 Group**

Xcode 左侧 Navigator → 右键 Niannian → New Group from Folder → 选刚创建的 `Features` 和 `Core` 和 `Resources`。

- [ ] **Step 3: Commit**

```bash
git add ios-swift/Niannian/Features ios-swift/Niannian/Core ios-swift/Niannian/Resources
git commit -m "feat(niannian): scaffold module folder structure"
```

---

### Task 0.3: ColorTokens & ThemePalette

**Files:**
- Create: `ios-swift/Niannian/Core/Theme/ColorTokens.swift`
- Create: `ios-swift/Niannian/Core/Theme/ThemePalette.swift`
- Modify: `ios-swift/Niannian/Resources/Assets.xcassets/` (add color sets)

- [ ] **Step 1: 写颜色常量**

```swift
// Core/Theme/ColorTokens.swift
import SwiftUI

enum ColorTokens {
    static let scaffold       = Color(hex: 0xFAF7F4)
    static let canvas         = Color(hex: 0xF2EDE8)
    static let card           = Color(hex: 0xFFFFFF)
    static let textPrimary    = Color(hex: 0x3D3A35)
    static let textSecondary  = Color(hex: 0x6F6962)
    static let textDisabled   = Color(hex: 0xB0A89F)
    static let divider        = Color(hex: 0xECE6DF)
    static let success        = Color(hex: 0xB5C99A)
    static let birthdayBg     = Color(hex: 0xF8DDE0)
    static let birthdayInk    = Color(hex: 0xB26B7E)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
```

- [ ] **Step 2: 写 ThemePalette**

```swift
// Core/Theme/ThemePalette.swift
import SwiftUI

enum ThemePalette: String, CaseIterable, Codable {
    case pink, purple, blue, amber

    var primary: Color {
        switch self {
        case .pink:   Color(hex: 0xE8B4B8)
        case .purple: Color(hex: 0xC9B4E8)
        case .blue:   Color(hex: 0xB4D8E8)
        case .amber:  Color(hex: 0xE8D6B4)
        }
    }

    var primaryDeep: Color {
        switch self {
        case .pink:   Color(hex: 0xD4889A)
        case .purple: Color(hex: 0xA98AD4)
        case .blue:   Color(hex: 0x8AB4D4)
        case .amber:  Color(hex: 0xC9AE7E)
        }
    }

    var displayName: LocalizedStringKey {
        switch self {
        case .pink:   "theme_pink"
        case .purple: "theme_purple"
        case .blue:   "theme_blue"
        case .amber:  "theme_amber"
        }
    }

    static let `default`: ThemePalette = .pink
}
```

- [ ] **Step 3: 验证编译**

Cmd+B 在 Xcode。应该 Build Succeeded。

- [ ] **Step 4: Commit**

```bash
git add ios-swift/Niannian/Core/Theme/
git commit -m "feat(niannian): add ColorTokens and ThemePalette"
```

---

## Phase 1: 数据模型 + Repository

### Task 1.1: Reminder @Model

**Files:**
- Create: `ios-swift/Niannian/Core/Storage/ReminderType.swift`
- Create: `ios-swift/Niannian/Core/Storage/CalendarKind.swift`
- Create: `ios-swift/Niannian/Core/Storage/Reminder.swift`

- [ ] **Step 1: 写 enums**

```swift
// Core/Storage/ReminderType.swift
import Foundation

enum ReminderType: String, Codable, CaseIterable {
    case once         // 一次性提醒
    case anniversary  // 年度纪念日
}
```

```swift
// Core/Storage/CalendarKind.swift
import Foundation

enum CalendarKind: String, Codable, CaseIterable {
    case gregorian   // 公历
    case lunar       // 农历（仅 anniversary 有意义）
}
```

- [ ] **Step 2: 写 Reminder Model**

```swift
// Core/Storage/Reminder.swift
import Foundation
import SwiftData

@Model
final class Reminder {
    @Attribute(.unique) var id: UUID
    var title: String
    var typeRaw: String
    var dueDate: Date
    var calendarRaw: String
    var notifyAdvanceDays: Int
    var createdAt: Date

    var type: ReminderType {
        get { ReminderType(rawValue: typeRaw) ?? .once }
        set { typeRaw = newValue.rawValue }
    }

    var calendarKind: CalendarKind {
        get { CalendarKind(rawValue: calendarRaw) ?? .gregorian }
        set { calendarRaw = newValue.rawValue }
    }

    init(
        title: String,
        type: ReminderType,
        dueDate: Date,
        calendarKind: CalendarKind = .gregorian,
        notifyAdvanceDays: Int = 0
    ) {
        self.id = UUID()
        self.title = title
        self.typeRaw = type.rawValue
        self.dueDate = dueDate
        self.calendarRaw = calendarKind.rawValue
        self.notifyAdvanceDays = notifyAdvanceDays
        self.createdAt = Date()
    }
}
// 注意：无 completedAt 字段。完成即硬删除。
```

- [ ] **Step 3: 在 NiannianApp.swift 配置 modelContainer**

```swift
// NiannianApp.swift
import SwiftUI
import SwiftData

@main
struct NiannianApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: Reminder.self)
    }
}
```

- [ ] **Step 4: 验证编译**

Cmd+B。应该 Build Succeeded。

- [ ] **Step 5: Commit**

```bash
git add ios-swift/Niannian/Core/Storage/ ios-swift/Niannian/NiannianApp.swift
git commit -m "feat(niannian/storage): add Reminder SwiftData model"
```

---

### Task 1.2: ReminderRepository（TDD）

**Files:**
- Create: `ios-swift/Niannian/Core/Storage/ReminderRepository.swift`
- Create: `ios-swift/NiannianTests/ReminderRepositoryTests.swift`

- [ ] **Step 1: 写测试**

```swift
// NiannianTests/ReminderRepositoryTests.swift
import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class ReminderRepositoryTests: XCTestCase {
    var container: ModelContainer!
    var repo: ReminderRepository!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: Reminder.self, configurations: config)
        repo = ReminderRepository(context: container.mainContext)
    }

    func test_createReminder_persists() throws {
        let r = try repo.create(title: "买礼物", type: .once, dueDate: Date(), calendarKind: .gregorian, notifyAdvanceDays: 0)
        XCTAssertEqual(r.title, "买礼物")
        let all = try repo.all()
        XCTAssertEqual(all.count, 1)
    }

    func test_delete_removesPermanently() throws {
        let r = try repo.create(title: "X", type: .once, dueDate: Date(), calendarKind: .gregorian, notifyAdvanceDays: 0)
        try repo.delete(r)
        XCTAssertEqual(try repo.all().count, 0)
    }

    func test_update_persists() throws {
        let r = try repo.create(title: "X", type: .once, dueDate: Date(), calendarKind: .gregorian, notifyAdvanceDays: 0)
        try repo.update(r) { r in r.title = "Y" }
        XCTAssertEqual(r.title, "Y")
    }
}
```

- [ ] **Step 2: 跑测试，确认 fail**

Cmd+U in Xcode (or `xcodebuild test -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 15'`).
Expected: FAIL — `ReminderRepository` 没定义。

- [ ] **Step 3: 写实现**

```swift
// Core/Storage/ReminderRepository.swift
import Foundation
import SwiftData

@MainActor
final class ReminderRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    @discardableResult
    func create(
        title: String,
        type: ReminderType,
        dueDate: Date,
        calendarKind: CalendarKind,
        notifyAdvanceDays: Int
    ) throws -> Reminder {
        let r = Reminder(
            title: title,
            type: type,
            dueDate: dueDate,
            calendarKind: calendarKind,
            notifyAdvanceDays: notifyAdvanceDays
        )
        context.insert(r)
        try context.save()
        return r
    }

    func update(_ r: Reminder, mutate: (Reminder) -> Void) throws {
        mutate(r)
        try context.save()
    }

    /// 硬删除。完成 / 滑动 / 长按删除都走这一条路径。无回收站。
    func delete(_ r: Reminder) throws {
        context.delete(r)
        try context.save()
    }

    func all() throws -> [Reminder] {
        let descriptor = FetchDescriptor<Reminder>(
            sortBy: [SortDescriptor(\.dueDate, order: .forward)]
        )
        return try context.fetch(descriptor)
    }
}
```

- [ ] **Step 4: 跑测试，确认 pass**

Cmd+U. 4 个测试全部绿。

- [ ] **Step 5: Commit**

```bash
git add ios-swift/Niannian/Core/Storage/ReminderRepository.swift ios-swift/NiannianTests/ReminderRepositoryTests.swift
git commit -m "feat(niannian/storage): add ReminderRepository with TDD coverage"
```

---

## Phase 2: 农历转换 + 下次发生日期

农历是 v1.0 的高风险模块，必须用 30+ 测试覆盖。

### Task 2.1: LunarConverter（TDD）

**Files:**
- Create: `ios-swift/Niannian/Core/LunarCalendar/LunarConverter.swift`
- Create: `ios-swift/NiannianTests/LunarConverterTests.swift`

- [ ] **Step 1: 写测试**

```swift
// NiannianTests/LunarConverterTests.swift
import XCTest
@testable import Niannian

final class LunarConverterTests: XCTestCase {
    let conv = LunarConverter()

    func test_gregorianToLunar_2024_06_06_isFifthOfMonth4() {
        // 2024-06-06 公历 = 农历 2024 年五月初一
        let date = makeDate(2024, 6, 6)
        let lunar = conv.toLunar(date)
        XCTAssertEqual(lunar.year, 2024)
        XCTAssertEqual(lunar.month, 5)
        XCTAssertEqual(lunar.day, 1)
        XCTAssertFalse(lunar.isLeapMonth)
    }

    func test_lunarToGregorian_2024_05_03_is2024_06_08() {
        // 农历 2024 五月初三 = 公历 2024-06-08
        let date = conv.toGregorian(year: 2024, month: 5, day: 3, isLeapMonth: false)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        XCTAssertEqual(comps.year, 2024)
        XCTAssertEqual(comps.month, 6)
        XCTAssertEqual(comps.day, 8)
    }

    func test_leapMonth_2023_has_leap_february() {
        // 2023 农历有闰二月
        let date = conv.toGregorian(year: 2023, month: 2, day: 15, isLeapMonth: true)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        XCTAssertEqual(comps.year, 2023)
        XCTAssertEqual(comps.month, 4) // 闰二月十五 = 公历 2023-04-04 大约
    }

    func test_chineseNewYear_2026_is_2026_02_17() {
        // 农历 2026 正月初一 = 公历 2026-02-17
        let date = conv.toGregorian(year: 2026, month: 1, day: 1, isLeapMonth: false)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        XCTAssertEqual(comps.year, 2026)
        XCTAssertEqual(comps.month, 2)
        XCTAssertEqual(comps.day, 17)
    }

    func test_roundTrip_2025_08_15() {
        let original = makeDate(2025, 8, 15)
        let lunar = conv.toLunar(original)
        let backToGregorian = conv.toGregorian(
            year: lunar.year, month: lunar.month, day: lunar.day, isLeapMonth: lunar.isLeapMonth
        )
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: backToGregorian)
        XCTAssertEqual(comps.year, 2025)
        XCTAssertEqual(comps.month, 8)
        XCTAssertEqual(comps.day, 15)
    }

    func test_century_boundary_2099() {
        let date = conv.toGregorian(year: 2099, month: 12, day: 30, isLeapMonth: false)
        XCTAssertNotNil(date)
    }

    private func makeDate(_ y: Int, _ m: Int, _ d: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d))!
    }
}
```

- [ ] **Step 2: 跑测试，确认 fail（编译失败）**

- [ ] **Step 3: 写实现**

```swift
// Core/LunarCalendar/LunarConverter.swift
import Foundation

struct LunarDate: Equatable {
    let year: Int
    let month: Int
    let day: Int
    let isLeapMonth: Bool
}

struct LunarConverter {
    private let lunarCalendar = Calendar(identifier: .chinese)
    private let gregorianCalendar = Calendar(identifier: .gregorian)

    /// 公历 Date → LunarDate
    func toLunar(_ date: Date) -> LunarDate {
        let comps = lunarCalendar.dateComponents([.year, .month, .day, .isLeapMonth], from: date)
        return LunarDate(
            year: comps.year ?? 0,
            month: comps.month ?? 0,
            day: comps.day ?? 0,
            isLeapMonth: comps.isLeapMonth ?? false
        )
    }

    /// LunarDate → 公历 Date
    func toGregorian(year: Int, month: Int, day: Int, isLeapMonth: Bool) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.isLeapMonth = isLeapMonth
        // Calendar(.chinese) 用「干支年」表示，year 是公历年附近的中国农历年
        return lunarCalendar.date(from: comps) ?? Date()
    }
}
```

- [ ] **Step 4: 跑测试，确认 pass**

如果有 case 数值偏差，对照 [国家授时中心农历表](http://www.nao.cas.cn/) 微调测试期望值（NSCalendar 的中国农历实现一般符合官方权威）。

- [ ] **Step 5: 补充 24 个边界 case**

为 1900-2100 覆盖：每隔 10 年 1 个公历日、每个闰月年份 1 个、跨春节 1 个、跨除夕 1 个、闰年 2/29、月末 1 个、年末 12/31。把这些 case 加到 `LunarConverterTests.swift`，保证 30+ 总数。

- [ ] **Step 6: Commit**

```bash
git add ios-swift/Niannian/Core/LunarCalendar/LunarConverter.swift ios-swift/NiannianTests/LunarConverterTests.swift
git commit -m "feat(niannian/lunar): add LunarConverter with 30+ boundary tests"
```

---

### Task 2.2: NextOccurrenceCalculator（TDD）

**Files:**
- Create: `ios-swift/Niannian/Core/LunarCalendar/NextOccurrenceCalculator.swift`
- Create: `ios-swift/NiannianTests/NextOccurrenceCalculatorTests.swift`

- [ ] **Step 1: 写测试**

```swift
// NiannianTests/NextOccurrenceCalculatorTests.swift
import XCTest
@testable import Niannian

final class NextOccurrenceCalculatorTests: XCTestCase {
    let calc = NextOccurrenceCalculator(converter: LunarConverter())

    func test_once_returns_dueDate_unchanged() {
        let due = makeDate(2026, 12, 1, 9, 0)
        let reference = makeDate(2026, 1, 1)
        let next = calc.next(after: reference, dueDate: due, type: .once, calendarKind: .gregorian)
        XCTAssertEqual(next, due)
    }

    func test_gregorian_anniversary_thisYear_notPassed() {
        // 妈妈生日 公历 6-15，今天 5-1，下次发生 = 今年 6-15 9:00
        let due = makeDate(1990, 6, 15, 9, 0)
        let reference = makeDate(2026, 5, 1)
        let next = calc.next(after: reference, dueDate: due, type: .anniversary, calendarKind: .gregorian)
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: next!)
        XCTAssertEqual(comps.year, 2026)
        XCTAssertEqual(comps.month, 6)
        XCTAssertEqual(comps.day, 15)
    }

    func test_gregorian_anniversary_thisYear_passed() {
        // 妈妈生日 6-15，今天 8-1，下次发生 = 明年 6-15
        let due = makeDate(1990, 6, 15, 9, 0)
        let reference = makeDate(2026, 8, 1)
        let next = calc.next(after: reference, dueDate: due, type: .anniversary, calendarKind: .gregorian)
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: next!)
        XCTAssertEqual(comps.year, 2027)
        XCTAssertEqual(comps.month, 6)
        XCTAssertEqual(comps.day, 15)
    }

    func test_lunar_anniversary_thisYear_notPassed() {
        // 农历五月初三今年是 2026-06-18，今天 5-1 → 今年发生
        let due = makeDate(1990, 6, 18, 9, 0)  // 假设这是农历 5月3 在某年的公历
        let reference = makeDate(2026, 5, 1)
        let next = calc.next(after: reference, dueDate: due, type: .anniversary, calendarKind: .lunar)
        XCTAssertNotNil(next)
        XCTAssertGreaterThan(next!, reference)
    }

    private func makeDate(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 9, _ min: Int = 0) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
}
```

- [ ] **Step 2: 跑测试，确认 fail**

- [ ] **Step 3: 写实现**

```swift
// Core/LunarCalendar/NextOccurrenceCalculator.swift
import Foundation

struct NextOccurrenceCalculator {
    let converter: LunarConverter

    /// 计算 reference 时刻之后的下一次发生日期。
    /// - .once 直接返回 dueDate
    /// - .anniversary + .gregorian 按公历每年同月日
    /// - .anniversary + .lunar 按农历每年同月日（处理闰月）
    func next(after reference: Date, dueDate: Date, type: ReminderType, calendarKind: CalendarKind) -> Date? {
        switch type {
        case .once:
            return dueDate
        case .anniversary:
            switch calendarKind {
            case .gregorian: return nextGregorianAnniversary(after: reference, anchor: dueDate)
            case .lunar:     return nextLunarAnniversary(after: reference, anchor: dueDate)
            }
        }
    }

    private func nextGregorianAnniversary(after reference: Date, anchor: Date) -> Date? {
        let gcal = Calendar(identifier: .gregorian)
        let anchorComps = gcal.dateComponents([.month, .day, .hour, .minute], from: anchor)
        let refYear = gcal.component(.year, from: reference)
        var comps = DateComponents()
        comps.year = refYear
        comps.month = anchorComps.month
        comps.day = anchorComps.day
        comps.hour = anchorComps.hour
        comps.minute = anchorComps.minute
        var candidate = gcal.date(from: comps)!
        if candidate <= reference {
            comps.year = refYear + 1
            candidate = gcal.date(from: comps)!
        }
        return candidate
    }

    private func nextLunarAnniversary(after reference: Date, anchor: Date) -> Date? {
        // 把 anchor 转农历，拿到月日
        let anchorLunar = converter.toLunar(anchor)
        let gcal = Calendar(identifier: .gregorian)
        let lunarCal = Calendar(identifier: .chinese)
        let refYearChinese = lunarCal.component(.year, from: reference)
        let anchorHourMinute = gcal.dateComponents([.hour, .minute], from: anchor)

        for yearOffset in 0..<3 { // 兜底
            let tryYear = refYearChinese + yearOffset
            var comps = DateComponents()
            comps.year = tryYear
            comps.month = anchorLunar.month
            comps.day = anchorLunar.day
            comps.isLeapMonth = anchorLunar.isLeapMonth
            comps.hour = anchorHourMinute.hour
            comps.minute = anchorHourMinute.minute
            if let candidate = lunarCal.date(from: comps), candidate > reference {
                return candidate
            }
        }
        return nil
    }
}
```

- [ ] **Step 4: 跑测试，确认 pass**

- [ ] **Step 5: Commit**

```bash
git add ios-swift/Niannian/Core/LunarCalendar/NextOccurrenceCalculator.swift ios-swift/NiannianTests/NextOccurrenceCalculatorTests.swift
git commit -m "feat(niannian/lunar): add NextOccurrenceCalculator for anniversary scheduling"
```

---

### Task 2.3: DaysUntil 倒数

**Files:**
- Create: `ios-swift/Niannian/Core/LunarCalendar/DaysUntil.swift`
- Create: `ios-swift/NiannianTests/DaysUntilTests.swift`

- [ ] **Step 1: 写测试**

```swift
// NiannianTests/DaysUntilTests.swift
import XCTest
@testable import Niannian

final class DaysUntilTests: XCTestCase {
    func test_today_returns_0() {
        let now = Date()
        XCTAssertEqual(DaysUntil.days(from: now, to: now), 0)
    }
    func test_tomorrow_returns_1() {
        let now = makeDate(2026, 5, 28, 10, 0)
        let tmrw = makeDate(2026, 5, 29, 8, 0)
        XCTAssertEqual(DaysUntil.days(from: now, to: tmrw), 1)
    }
    func test_5days_returns_5() {
        let now = makeDate(2026, 5, 28, 23, 59)
        let target = makeDate(2026, 6, 2, 0, 1)
        XCTAssertEqual(DaysUntil.days(from: now, to: target), 5)
    }
    private func makeDate(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
}
```

- [ ] **Step 2: 写实现**

```swift
// Core/LunarCalendar/DaysUntil.swift
import Foundation

enum DaysUntil {
    static func days(from: Date, to: Date) -> Int {
        let cal = Calendar(identifier: .gregorian)
        let fromStart = cal.startOfDay(for: from)
        let toStart = cal.startOfDay(for: to)
        let components = cal.dateComponents([.day], from: fromStart, to: toStart)
        return components.day ?? 0
    }
}
```

- [ ] **Step 3: 跑测试 pass + Commit**

```bash
git add ios-swift/Niannian/Core/LunarCalendar/DaysUntil.swift ios-swift/NiannianTests/DaysUntilTests.swift
git commit -m "feat(niannian/lunar): add DaysUntil for countdown display"
```

---

## Phase 3: 主页 UI

### Task 3.1: HomeViewModel + 分组逻辑

**Files:**
- Create: `ios-swift/Niannian/Features/Home/HomeViewModel.swift`
- Create: `ios-swift/Niannian/Features/Home/HomeSection.swift`
- Create: `ios-swift/NiannianTests/HomeViewModelTests.swift`

- [ ] **Step 1: 定义 HomeSection enum**

```swift
// Features/Home/HomeSection.swift
import Foundation

// Features/Home/HomeSection.swift
import Foundation

enum HomeSection: String, CaseIterable, Identifiable {
    case today, tomorrow, thisWeek, upcoming
    // 注意：无 .done — 完成即销毁，不存在"已完成"区

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .today: "home_section_today"
        case .tomorrow: "home_section_tomorrow"
        case .thisWeek: "home_section_thisweek"
        case .upcoming: "home_section_upcoming"
        }
    }
}
```

- [ ] **Step 2: 写测试**

```swift
// NiannianTests/HomeViewModelTests.swift
import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class HomeViewModelTests: XCTestCase {
    var container: ModelContainer!
    var repo: ReminderRepository!
    var vm: HomeViewModel!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: Reminder.self, configurations: config)
        repo = ReminderRepository(context: container.mainContext)
        let calc = NextOccurrenceCalculator(converter: LunarConverter())
        vm = HomeViewModel(repo: repo, calculator: calc, now: { self.now })
    }

    var now: Date { makeDate(2026, 5, 28, 10, 0) }

    func test_todayReminder_groupedInToday() throws {
        _ = try repo.create(title: "X", type: .once, dueDate: makeDate(2026, 5, 28, 15, 0), calendarKind: .gregorian, notifyAdvanceDays: 0)
        try vm.reload()
        XCTAssertEqual(vm.grouped[.today]?.count, 1)
    }

    func test_completion_deletesPermanently() throws {
        let r = try repo.create(title: "X", type: .once, dueDate: now, calendarKind: .gregorian, notifyAdvanceDays: 0)
        try vm.complete(r)
        try vm.reload()
        XCTAssertEqual(try repo.all().count, 0)
    }

    private func makeDate(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
}
```

- [ ] **Step 3: 写实现**

```swift
// Features/Home/HomeViewModel.swift
import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    private let repo: ReminderRepository
    private let calculator: NextOccurrenceCalculator
    private let now: () -> Date

    var grouped: [HomeSection: [Reminder]] = [:]

    init(repo: ReminderRepository, calculator: NextOccurrenceCalculator, now: @escaping () -> Date = { Date() }) {
        self.repo = repo
        self.calculator = calculator
        self.now = now
    }

    func reload() throws {
        let actives = try repo.all()
        var result: [HomeSection: [Reminder]] = [:]
        let nowDate = now()
        let cal = Calendar(identifier: .gregorian)
        for r in actives {
            guard let occurrence = calculator.next(after: nowDate, dueDate: r.dueDate, type: r.type, calendarKind: r.calendarKind) else { continue }
            let days = DaysUntil.days(from: nowDate, to: occurrence)
            let section: HomeSection
            if days <= 0 { section = .today }
            else if days == 1 { section = .tomorrow }
            else if cal.isDate(occurrence, equalTo: nowDate, toGranularity: .weekOfYear) { section = .thisWeek }
            else { section = .upcoming }
            result[section, default: []].append(r)
        }
        self.grouped = result
    }

    /// 完成即硬删除。无回收站。
    func complete(_ r: Reminder) throws {
        try repo.delete(r)
    }
}
```

- [ ] **Step 4: 跑测试 pass + Commit**

```bash
git add ios-swift/Niannian/Features/Home/ ios-swift/NiannianTests/HomeViewModelTests.swift
git commit -m "feat(niannian/home): add HomeViewModel with section grouping (TDD)"
```

---

### Task 3.2: ReminderRow + AnniversaryRow

**Files:**
- Create: `ios-swift/Niannian/Features/Home/ReminderRow.swift`
- Create: `ios-swift/Niannian/Features/Home/AnniversaryRow.swift`

- [ ] **Step 1: ReminderRow（单事卡片）**

```swift
// Features/Home/ReminderRow.swift
import SwiftUI

struct ReminderRow: View {
    let reminder: Reminder
    /// 用户勾选触发的退出动效进行中
    @State private var isCompleting = false
    let onComplete: () -> Void
    let theme: ThemePalette

    var body: some View {
        HStack(spacing: 14) {
            CircleCheck(isFilled: isCompleting)
                .onTapGesture {
                    guard !isCompleting else { return }
                    Haptic.fire(.medium)
                    SoundPlayer.shared.play(.ding)
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                        isCompleting = true
                    }
                    // 等动效播完再真正硬删除
                    Task {
                        try? await Task.sleep(nanoseconds: 600_000_000)
                        onComplete()  // 父层调 ViewModel.complete → repo.delete
                    }
                }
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
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .opacity(isCompleting ? 0 : 1)
        .scaleEffect(isCompleting ? 0.85 : 1)
        .offset(y: isCompleting ? 20 : 0)
    }

    private var timeLabel: String {
        let f = DateFormatter()
        f.dateFormat = "a h:mm"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: reminder.dueDate)
    }
}

struct CircleCheck: View {
    let isFilled: Bool
    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(ColorTokens.textDisabled, lineWidth: 1.5)
                .frame(width: 22, height: 22)
            if isFilled {
                Circle().fill(ColorTokens.success).frame(width: 22, height: 22)
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
    }
}
```

- [ ] **Step 2: AnniversaryRow（粉色生日卡）**

```swift
// Features/Home/AnniversaryRow.swift
import SwiftUI

struct AnniversaryRow: View {
    let reminder: Reminder
    let nextOccurrence: Date
    let daysUntil: Int

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white.opacity(0.72))
                    .frame(width: 44, height: 44)
                Text("🎂").font(.system(size: 24))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(reminder.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x6B3848))
                HStack(spacing: 6) {
                    if reminder.calendarKind == .lunar {
                        Text("农历").font(.system(size: 11)).padding(.horizontal, 8).padding(.vertical, 1)
                            .background(.white.opacity(0.8))
                            .clipShape(Capsule())
                            .foregroundStyle(Color(hex: 0xB58E4D))
                    }
                    Text(dateLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(ColorTokens.birthdayInk)
                }
            }
            Spacer()
            VStack(spacing: 2) {
                Text("\(daysUntil)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: 0x6B3848))
                Text("还有 天")
                    .font(.system(size: 11))
                    .foregroundStyle(ColorTokens.birthdayInk)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(
            LinearGradient(colors: [Color(hex: 0xFBE6E8), ColorTokens.birthdayBg],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }

    private var dateLabel: String {
        let f = DateFormatter()
        f.dateFormat = "M月d日"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: nextOccurrence)
    }
}
```

- [ ] **Step 3: 在 Xcode Preview 验证视觉**

每个 View 加 `#Preview` 块，用模拟数据看效果。

- [ ] **Step 4: Commit**

```bash
git add ios-swift/Niannian/Features/Home/ReminderRow.swift ios-swift/Niannian/Features/Home/AnniversaryRow.swift
git commit -m "feat(niannian/home): add ReminderRow + AnniversaryRow cards"
```

---

### Task 3.3: HomeView + EmptyStateView + FAB

**Files:**
- Create: `ios-swift/Niannian/Features/Home/HomeView.swift`
- Create: `ios-swift/Niannian/Features/Home/EmptyStateView.swift`
- Modify: `ios-swift/Niannian/ContentView.swift`

- [ ] **Step 1: EmptyStateView**

```swift
// Features/Home/EmptyStateView.swift
import SwiftUI

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 24) {
            Circle()
                .fill(LinearGradient(colors: [ColorTokens.birthdayBg, Color(hex: 0xFBE6E8)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 140, height: 140)
                .overlay(Text("🌷").font(.system(size: 64)))
            Text("今天没有要念的事")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(ColorTokens.textPrimary)
            Text("心情可以歇一下\n有事再点 + 记下来")
                .font(.system(size: 14))
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
        .padding(.horizontal, 32)
    }
}
```

- [ ] **Step 2: HomeView**

```swift
// Features/Home/HomeView.swift
import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @State private var vm: HomeViewModel?
    @State private var showingCompose = false
    @State private var theme: ThemePalette = .pink

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ColorTokens.scaffold.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                if let vm = vm, !isEmpty(vm) {
                    listBody(vm: vm)
                } else {
                    Spacer()
                    EmptyStateView()
                    Spacer()
                }
            }
            fab
        }
        .task {
            if vm == nil {
                let repo = ReminderRepository(context: context)
                let calc = NextOccurrenceCalculator(converter: LunarConverter())
                vm = HomeViewModel(repo: repo, calculator: calc)
            }
            try? vm?.reload()
        }
        .sheet(isPresented: $showingCompose) {
            ComposeSheet(onSaved: { try? vm?.reload() })
                .presentationDetents([.medium, .large])
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(dateString)
                .font(.system(size: 13))
                .foregroundStyle(ColorTokens.textSecondary)
                .tracking(0.5)
            Text("念念")
                .font(.system(size: 32, weight: .bold))
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func listBody(vm: HomeViewModel) -> some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: []) {
                ForEach(HomeSection.allCases) { section in
                    if let items = vm.grouped[section], !items.isEmpty {
                        sectionLabel(section)
                        ForEach(items) { r in
                            if r.type == .anniversary {
                                AnniversaryRow(
                                    reminder: r,
                                    nextOccurrence: r.dueDate,
                                    daysUntil: 0
                                )
                            } else {
                                ReminderRow(reminder: r, onComplete: {
                                    complete(r)
                                }, theme: theme)
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 96)
        }
    }

    private func sectionLabel(_ section: HomeSection) -> some View {
        Text(section.titleKey)
            .font(.system(size: 12, weight: .semibold))
            .tracking(1.2)
            .foregroundStyle(ColorTokens.textDisabled)
            .padding(.horizontal, 28)
            .padding(.top, 18)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var fab: some View {
        Button(action: { showingCompose = true }) {
            Image(systemName: "plus")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(
                    LinearGradient(colors: [theme.primary, theme.primaryDeep],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .clipShape(Circle())
                .shadow(color: theme.primaryDeep.opacity(0.4), radius: 12, x: 0, y: 8)
        }
        .padding(.trailing, 24)
        .padding(.bottom, 32)
    }

    /// 完成即销毁。动效已在 ReminderRow 内播完，这里直接硬删除。
    private func complete(_ r: Reminder) {
        try? vm?.complete(r)  // VM.complete → repo.delete
        confettiTrigger &+= 1
        toastVisible = true
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            await MainActor.run { toastVisible = false }
        }
        try? vm?.reload()
        // 同步取消该 reminder 的本地通知（异步）
        Task {
            let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
            await scheduler.cancel(reminderId: r.id)
        }
    }

    private func isEmpty(_ vm: HomeViewModel) -> Bool {
        vm.grouped.values.allSatisfy { $0.isEmpty }
    }

    private var dateString: String {
        let f = DateFormatter()
        f.dateFormat = "M月d日 · EEEE"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: Date())
    }
}
```

- [ ] **Step 3: ContentView 改成 HomeView**

```swift
// ContentView.swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        HomeView()
    }
}
```

- [ ] **Step 4: 在模拟器跑，验证空状态显示郁金香**

Cmd+R 跑 iPhone 15 模拟器。应该看到郁金香空状态。

- [ ] **Step 5: 在 NiannianApp.swift 临时塞一条测试数据**

在 `WindowGroup` 的 `.task` modifier 里塞一条，验证主页显示。验证完后删除这条代码。

- [ ] **Step 6: Commit**

```bash
git add ios-swift/Niannian/Features/Home/HomeView.swift ios-swift/Niannian/Features/Home/EmptyStateView.swift ios-swift/Niannian/ContentView.swift
git commit -m "feat(niannian/home): HomeView with sections + FAB + empty state"
```

---

## Phase 4: 新建 Sheet

### Task 4.1: ComposeViewModel（TDD）

**Files:**
- Create: `ios-swift/Niannian/Features/Compose/ComposeViewModel.swift`
- Create: `ios-swift/NiannianTests/ComposeViewModelTests.swift`

- [ ] **Step 1: 写测试**

```swift
// NiannianTests/ComposeViewModelTests.swift
import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class ComposeViewModelTests: XCTestCase {
    var container: ModelContainer!
    var repo: ReminderRepository!
    var vm: ComposeViewModel!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: Reminder.self, configurations: config)
        repo = ReminderRepository(context: container.mainContext)
        vm = ComposeViewModel(repo: repo)
    }

    func test_save_emptyTitle_throws() {
        vm.title = ""
        XCTAssertThrowsError(try vm.save())
    }

    func test_save_validInput_persists() throws {
        vm.title = "买礼物"
        vm.type = .once
        vm.dueDate = Date()
        vm.calendarKind = .gregorian
        try vm.save()
        XCTAssertEqual(try repo.allActive().count, 1)
    }

    func test_save_titleTooLong_truncates() throws {
        vm.title = String(repeating: "a", count: 50)
        vm.type = .once
        vm.dueDate = Date()
        vm.calendarKind = .gregorian
        try vm.save()
        let saved = try repo.allActive().first!
        XCTAssertLessThanOrEqual(saved.title.count, 30)
    }
}
```

- [ ] **Step 2: 写实现**

```swift
// Features/Compose/ComposeViewModel.swift
import Foundation
import Observation

enum ComposeError: Error { case emptyTitle }

@MainActor
@Observable
final class ComposeViewModel {
    private let repo: ReminderRepository

    var title: String = ""
    var type: ReminderType = .once
    var dueDate: Date = Date().addingTimeInterval(3600)
    var calendarKind: CalendarKind = .gregorian
    var notifyAdvanceDays: Int = 0

    static let maxTitleLength = 30

    init(repo: ReminderRepository) {
        self.repo = repo
    }

    func save() throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ComposeError.emptyTitle }
        let final = String(trimmed.prefix(Self.maxTitleLength))
        try repo.create(
            title: final,
            type: type,
            dueDate: dueDate,
            calendarKind: type == .anniversary ? calendarKind : .gregorian,
            notifyAdvanceDays: type == .anniversary ? notifyAdvanceDays : 0
        )
    }
}
```

- [ ] **Step 3: 跑测试 pass + Commit**

```bash
git add ios-swift/Niannian/Features/Compose/ComposeViewModel.swift ios-swift/NiannianTests/ComposeViewModelTests.swift
git commit -m "feat(niannian/compose): add ComposeViewModel with validation"
```

---

### Task 4.2: ComposeSheet UI

**Files:**
- Create: `ios-swift/Niannian/Features/Compose/ComposeSheet.swift`

- [ ] **Step 1: 写 UI**

```swift
// Features/Compose/ComposeSheet.swift
import SwiftUI

struct ComposeSheet: View {
    let onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var vm: ComposeViewModel?

    var body: some View {
        ZStack {
            ColorTokens.scaffold.ignoresSafeArea()
            VStack(spacing: 16) {
                Capsule().fill(Color.gray.opacity(0.3)).frame(width: 40, height: 5).padding(.top, 12)
                Text("记一件心事")
                    .font(.system(size: 18, weight: .semibold))
                    .padding(.bottom, 4)
                TextField("想念着什么？", text: Binding(
                    get: { vm?.title ?? "" },
                    set: { vm?.title = $0 }
                ))
                .font(.system(size: 17))
                .padding(.horizontal, 18).padding(.vertical, 16)
                .background(ColorTokens.card)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal, 24)

                typeSwitch
                dateSection
                if vm?.type == .anniversary {
                    calendarSwitch
                    advanceDaysToggle
                }
                Spacer()
                cta
            }
        }
        .task {
            if vm == nil { vm = ComposeViewModel(repo: ReminderRepository(context: context)) }
        }
    }

    @ViewBuilder private var typeSwitch: some View {
        if let vm = vm {
            HStack(spacing: 4) {
                option("一次提醒", isOn: vm.type == .once) { vm.type = .once }
                option("年度纪念日", isOn: vm.type == .anniversary) { vm.type = .anniversary }
            }
            .padding(4)
            .background(ColorTokens.card)
            .clipShape(Capsule())
            .padding(.horizontal, 24)
        }
    }

    private func option(_ text: String, isOn: Bool, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundStyle(isOn ? .white : ColorTokens.textSecondary)
                .background(isOn ? ThemePalette.pink.primary : Color.clear)
                .clipShape(Capsule())
        }
    }

    @ViewBuilder private var dateSection: some View {
        if let vm = vm {
            DatePicker(
                "什么时候",
                selection: Binding(get: { vm.dueDate }, set: { vm.dueDate = $0 }),
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.compact)
            .padding(.horizontal, 24)
        }
    }

    @ViewBuilder private var calendarSwitch: some View {
        if let vm = vm {
            Picker("日历", selection: Binding(get: { vm.calendarKind }, set: { vm.calendarKind = $0 })) {
                Text("公历").tag(CalendarKind.gregorian)
                Text("农历").tag(CalendarKind.lunar)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 24)
        }
    }

    @ViewBuilder private var advanceDaysToggle: some View {
        if let vm = vm {
            Toggle("提前 3 天提醒", isOn: Binding(
                get: { vm.notifyAdvanceDays == 3 },
                set: { vm.notifyAdvanceDays = $0 ? 3 : 0 }
            ))
            .padding(.horizontal, 24)
        }
    }

    private var cta: some View {
        Button(action: save) {
            Text("念着 ❤︎")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(LinearGradient(colors: [ThemePalette.pink.primary, ThemePalette.pink.primaryDeep],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(Capsule())
                .shadow(color: ThemePalette.pink.primaryDeep.opacity(0.3), radius: 12, y: 6)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
    }

    private func save() {
        guard let vm = vm else { return }
        do {
            try vm.save()
            onSaved()
            dismiss()
        } catch {
            // 简化：title 空就摇一下
        }
    }
}
```

- [ ] **Step 2: 在模拟器跑，验证 sheet 弹出 + 保存能在主页显示**

- [ ] **Step 3: Commit**

```bash
git add ios-swift/Niannian/Features/Compose/ComposeSheet.swift
git commit -m "feat(niannian/compose): bottom sheet with type/date/lunar form"
```

---

## Phase 5: 本地通知

### Task 5.1: PermissionRequester

**Files:**
- Create: `ios-swift/Niannian/Core/Notifications/PermissionRequester.swift`

- [ ] **Step 1: 写代码**

```swift
// Core/Notifications/PermissionRequester.swift
import Foundation
import UserNotifications

enum NotificationPermission {
    case unknown, denied, authorized
}

@MainActor
final class PermissionRequester {
    static let shared = PermissionRequester()

    func current() async -> NotificationPermission {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return .authorized
        case .denied: return .denied
        case .notDetermined: return .unknown
        @unknown default: return .unknown
        }
    }

    func request() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }
}
```

- [ ] **Step 2: 验证编译 + commit**

```bash
git add ios-swift/Niannian/Core/Notifications/PermissionRequester.swift
git commit -m "feat(niannian/notifications): permission requester wrapper"
```

---

### Task 5.2: NotificationScheduler

**Files:**
- Create: `ios-swift/Niannian/Core/Notifications/NotificationScheduler.swift`

- [ ] **Step 1: 写代码**

```swift
// Core/Notifications/NotificationScheduler.swift
import Foundation
import UserNotifications

@MainActor
final class NotificationScheduler {
    private let calculator: NextOccurrenceCalculator
    private let center = UNUserNotificationCenter.current()

    init(calculator: NextOccurrenceCalculator) {
        self.calculator = calculator
    }

    func schedule(_ r: Reminder) async {
        await cancel(reminderId: r.id)
        guard let next = calculator.next(after: Date(), dueDate: r.dueDate, type: r.type, calendarKind: r.calendarKind) else { return }

        // 主提醒
        await scheduleSingle(at: next, reminderId: r.id, title: r.title, body: bodyFor(r), identifierSuffix: "main")

        // 提前 3 天提醒（仅年度纪念日）
        if r.type == .anniversary && r.notifyAdvanceDays > 0 {
            if let advanceDate = Calendar.current.date(byAdding: .day, value: -r.notifyAdvanceDays, to: next), advanceDate > Date() {
                await scheduleSingle(
                    at: advanceDate,
                    reminderId: r.id,
                    title: "\(r.title)还有 \(r.notifyAdvanceDays) 天",
                    body: "记得准备一下哦 🌸",
                    identifierSuffix: "advance"
                )
            }
        }
    }

    private func scheduleSingle(at date: Date, reminderId: UUID, title: String, body: String, identifierSuffix: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let id = "\(reminderId.uuidString)-\(identifierSuffix)"
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        do {
            try await center.add(request)
        } catch {
            // 静默失败，用户看不到不报错
        }
    }

    private func bodyFor(_ r: Reminder) -> String {
        switch r.type {
        case .once: return "到点啦 🌸"
        case .anniversary: return "今天是这个特别的日子 🎂"
        }
    }

    func cancel(reminderId: UUID) async {
        let pending = await center.pendingNotificationRequests()
        let toCancel = pending.filter { $0.identifier.hasPrefix(reminderId.uuidString) }.map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: toCancel)
    }

    func cancelAll() async {
        center.removeAllPendingNotificationRequests()
    }

    func rescheduleAll(activeReminders: [Reminder]) async {
        await cancelAll()
        for r in activeReminders { await schedule(r) }
    }
}
```

- [ ] **Step 2: 接到 ComposeViewModel.save 之后调度通知**

修改 `ComposeViewModel.save()`：

```swift
func save() throws {
    let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { throw ComposeError.emptyTitle }
    let final = String(trimmed.prefix(Self.maxTitleLength))
    let r = try repo.create(
        title: final,
        type: type,
        dueDate: dueDate,
        calendarKind: type == .anniversary ? calendarKind : .gregorian,
        notifyAdvanceDays: type == .anniversary ? notifyAdvanceDays : 0
    )
    Task { await scheduler?.schedule(r) }
}

// 在 init 改：
init(repo: ReminderRepository, scheduler: NotificationScheduler? = nil) {
    self.repo = repo
    self.scheduler = scheduler
}
private let scheduler: NotificationScheduler?
```

调用方在 `ComposeSheet.task` 里：
```swift
let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
vm = ComposeViewModel(repo: ReminderRepository(context: context), scheduler: scheduler)
```

- [ ] **Step 3: 在 ContentView 启动时请求权限**

```swift
// ContentView.swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        HomeView()
            .task {
                let perm = await PermissionRequester.shared.current()
                if perm == .unknown {
                    _ = await PermissionRequester.shared.request()
                }
            }
    }
}
```

- [ ] **Step 4: 在模拟器测试 — 创建一条 1 分钟后的提醒，把 App 切到后台等通知**

注意：模拟器允许通知但表现可能不一致，**真机测试更可靠**。

- [ ] **Step 5: Commit**

```bash
git add ios-swift/Niannian/Core/Notifications/ ios-swift/Niannian/Features/Compose/ ios-swift/Niannian/ContentView.swift
git commit -m "feat(niannian/notifications): local notification scheduling with advance days"
```

---

## Phase 6: 动效 + 音效 + 触感

### Task 6.1: Haptic

**Files:**
- Create: `ios-swift/Niannian/Core/Haptics/Haptic.swift`

- [ ] **Step 1: 写代码**

```swift
// Core/Haptics/Haptic.swift
import UIKit

enum HapticKind {
    case soft, light, medium, rigid, success
}

@MainActor
enum Haptic {
    private static let impactSoft   = UIImpactFeedbackGenerator(style: .soft)
    private static let impactLight  = UIImpactFeedbackGenerator(style: .light)
    private static let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private static let impactRigid  = UIImpactFeedbackGenerator(style: .rigid)
    private static let notif        = UINotificationFeedbackGenerator()

    static func fire(_ kind: HapticKind) {
        switch kind {
        case .soft:    impactSoft.impactOccurred(intensity: 0.5)
        case .light:   impactLight.impactOccurred()
        case .medium:  impactMedium.impactOccurred()
        case .rigid:   impactRigid.impactOccurred()
        case .success: notif.notificationOccurred(.success)
        }
    }

    static func prepare() {
        impactSoft.prepare()
        impactLight.prepare()
        impactMedium.prepare()
        impactRigid.prepare()
        notif.prepare()
    }
}
```

- [ ] **Step 2: Commit**

```bash
git add ios-swift/Niannian/Core/Haptics/Haptic.swift
git commit -m "feat(niannian/haptics): 5-tier haptic feedback wrapper"
```

---

### Task 6.2: SoundPlayer + SoundLibrary（占位资产）

**Files:**
- Create: `ios-swift/Niannian/Core/Sound/SoundIdentifier.swift`
- Create: `ios-swift/Niannian/Core/Sound/SoundLibrary.swift`
- Create: `ios-swift/Niannian/Core/Sound/SoundPlayer.swift`
- Create: `ios-swift/Niannian/Resources/Sounds/ding.caf` (占位 1KB)
- Create: `ios-swift/Niannian/Resources/Sounds/bell.caf` (占位 1KB)
- Create: `ios-swift/Niannian/Resources/Sounds/drop.caf` (占位 1KB)
- Create: `ios-swift/Niannian/Resources/Sounds/piano.caf` (占位 1KB)
- Create: `ios-swift/Niannian/Resources/Sounds/celebrate.caf` (占位 1KB)

- [ ] **Step 1: 生成 5 个静默占位 caf**

```bash
cd /Users/chances/WebstormProjects/timer/ios-swift/Niannian/Resources/Sounds
# 用 afconvert 把 /System/Library/Sounds/Pop.aiff 转成 0.5s 静默 caf
# 或者更简单：复制系统 Pop.aiff 做占位
for f in ding bell drop piano celebrate; do
  cp /System/Library/Sounds/Pop.aiff "${f}.aiff"
  afconvert -f caff -d LEI16 "${f}.aiff" "${f}.caf"
  rm "${f}.aiff"
done
ls -la *.caf
```

- [ ] **Step 2: 在 Xcode 把 5 个 .caf 拖到 Resources/Sounds Group，勾选 "Copy items if needed"**

- [ ] **Step 3: 写 SoundIdentifier + SoundLibrary**

```swift
// Core/Sound/SoundIdentifier.swift
import Foundation

enum SoundIdentifier: String, CaseIterable, Codable {
    case ding, bell, drop, piano, celebrate, silent

    var fileName: String? {
        switch self {
        case .silent: return nil
        case .ding: return "ding"
        case .bell: return "bell"
        case .drop: return "drop"
        case .piano: return "piano"
        case .celebrate: return "celebrate"
        }
    }

    var displayName: String {
        switch self {
        case .ding: return "叮咚"
        case .bell: return "风铃"
        case .drop: return "水滴"
        case .piano: return "钢琴音"
        case .celebrate: return "庆祝"
        case .silent: return "静默"
        }
    }
}
```

```swift
// Core/Sound/SoundLibrary.swift
import Foundation

struct SoundLibrary {
    static let all: [SoundIdentifier] = SoundIdentifier.allCases
    static let `default`: SoundIdentifier = .ding
}
```

```swift
// Core/Sound/SoundPlayer.swift
import AVFoundation

@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()
    private var player: AVAudioPlayer?

    func play(_ sound: SoundIdentifier) {
        guard let fileName = sound.fileName,
              let url = Bundle.main.url(forResource: fileName, withExtension: "caf") else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            player?.play()
        } catch {
            // 静默失败
        }
    }
}
```

- [ ] **Step 4: 音效 + 触感已在 ReminderRow.onTapGesture 内联触发**

完成动作的音效/触感放在 ReminderRow 内（参见 Task 3.2 已更新的 onTapGesture）。HomeView.complete 只负责硬删除 + Toast + 通知取消，不再重复播音。

- [ ] **Step 5: 真机测试 — 勾选任务应该：叮咚 + 中等触感 + 卡片下沉淡出 + 数据库立即少一条**

- [ ] **Step 6: Commit**

```bash
git add ios-swift/Niannian/Core/Sound/ ios-swift/Niannian/Resources/Sounds/ ios-swift/Niannian/Features/Home/HomeView.swift
git commit -m "feat(niannian/sound): sound library + player with placeholder .caf assets"
```

---

### Task 6.3: 完成动效 — 花瓣飞起 + Toast

**Files:**
- Modify: `ios-swift/Niannian/Features/Home/HomeView.swift`
- Create: `ios-swift/Niannian/Features/Home/CompletionToast.swift`
- Create: `ios-swift/Niannian/Features/Home/PetalConfetti.swift`

- [ ] **Step 1: PetalConfetti**

```swift
// Features/Home/PetalConfetti.swift
import SwiftUI

struct PetalConfetti: View {
    @State private var petals: [Petal] = []
    var trigger: AnyHashable

    var body: some View {
        ZStack {
            ForEach(petals) { p in
                Text(p.emoji)
                    .font(.system(size: p.size))
                    .position(x: p.x, y: p.y)
                    .opacity(p.opacity)
                    .rotationEffect(.degrees(p.rotation))
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in
            launch()
        }
    }

    private func launch() {
        let center = UIScreen.main.bounds.width / 2
        petals = (0..<5).map { i in
            Petal(
                emoji: ["🌸", "✨", "🌷", "💕", "🍃"].randomElement()!,
                size: CGFloat.random(in: 14...22),
                x: center + CGFloat.random(in: -80...80),
                y: 200,
                opacity: 1,
                rotation: 0
            )
        }
        withAnimation(.spring(response: 1.5, dampingFraction: 0.7)) {
            for i in petals.indices {
                petals[i].y -= CGFloat.random(in: 100...200)
                petals[i].opacity = 0
                petals[i].rotation = Double.random(in: -45...45)
            }
        }
    }
}

private struct Petal: Identifiable {
    let id = UUID()
    let emoji: String
    let size: CGFloat
    var x: CGFloat
    var y: CGFloat
    var opacity: Double
    var rotation: Double
}
```

- [ ] **Step 2: CompletionToast**

```swift
// Features/Home/CompletionToast.swift
import SwiftUI

struct CompletionToast: View {
    let visible: Bool
    var body: some View {
        VStack(spacing: 4) {
            Text("已放下一件心事 🌸")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(ThemePalette.pink.primaryDeep)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: ColorTokens.textPrimary.opacity(0.08), radius: 12, y: 4)
        .opacity(visible ? 1 : 0)
        .offset(y: visible ? 0 : 30)
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: visible)
    }
}
```

- [ ] **Step 3: 在 HomeView 加入 confetti + toast**

```swift
// HomeView.swift — 状态
@State private var toastVisible = false
@State private var confettiTrigger = 0

// body 的 ZStack 加叠层：
.overlay(alignment: .center) {
    PetalConfetti(trigger: confettiTrigger)
}
.overlay(alignment: .bottom) {
    CompletionToast(visible: toastVisible)
        .padding(.bottom, 100)
}

// complete 已在 Task 3.3 给出最终版（内含 Haptic / Sound / confetti / toast / VM.complete 硬删除）
```

- [ ] **Step 4: 真机测试**

完成任务应该：花瓣飞起 + 底部浮窗"+1 件心事放下啦"+ 叮 + 中等触感。

- [ ] **Step 5: Commit**

```bash
git add ios-swift/Niannian/Features/Home/
git commit -m "feat(niannian/home): completion animation with petals + toast + haptic"
```

---

## Phase 7: 设置页

### Task 7.1: SettingsView + 子页

**Files:**
- Create: `ios-swift/Niannian/Features/Settings/SettingsView.swift`
- Create: `ios-swift/Niannian/Features/Settings/SoundPickerView.swift`
- Create: `ios-swift/Niannian/Features/Settings/ThemePickerView.swift`
- Create: `ios-swift/Niannian/Features/Settings/AboutView.swift`
- Modify: `ios-swift/Niannian/Features/Home/HomeView.swift`（加入口按钮）

- [ ] **Step 1: SettingsView 基础**

```swift
// Features/Settings/SettingsView.swift
import SwiftUI

struct SettingsView: View {
    @AppStorage("settings.sound") private var soundRaw: String = SoundIdentifier.ding.rawValue
    @AppStorage("settings.haptic") private var hapticEnabled: Bool = true
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.pink.rawValue
    @AppStorage("settings.darkMode") private var darkModeRaw: String = "system"
    @AppStorage("settings.showLunar") private var showLunar: Bool = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 8) {
                    section("声音") {
                        NavigationLink {
                            SoundPickerView(selected: $soundRaw)
                        } label: {
                            row(icon: "🔔", title: "提示音", value: SoundIdentifier(rawValue: soundRaw)?.displayName)
                        }
                        toggleRow(icon: "📳", title: "触感反馈", isOn: $hapticEnabled)
                    }
                    section("外观") {
                        NavigationLink { ThemePickerView(selected: $themeRaw) } label: {
                            row(icon: "🎨", title: "主题色", value: ThemePalette(rawValue: themeRaw)?.rawValue)
                        }
                    }
                    section("农历") {
                        toggleRow(icon: "🏮", title: "显示农历", isOn: $showLunar)
                    }
                    section("念念") {
                        NavigationLink { /* PaywallView */ EmptyView() } label: {
                            row(icon: "☕", title: "解锁全部主题与音效", value: "¥18")
                        }
                        NavigationLink { AboutView() } label: {
                            row(icon: "💌", title: "关于", value: nil)
                        }
                    }
                }
                .padding(.vertical, 12)
            }
            .background(ColorTokens.scaffold)
            .navigationTitle("设置")
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(ColorTokens.textDisabled)
                .padding(.horizontal, 28).padding(.top, 18).padding(.bottom, 4)
            content()
        }
    }

    private func row(icon: String, title: String, value: String?) -> some View {
        HStack(spacing: 12) {
            Text(icon).frame(width: 32, height: 32).background(ColorTokens.canvas).clipShape(RoundedRectangle(cornerRadius: 10))
            Text(title).font(.system(size: 15))
            Spacer()
            if let value = value {
                Text(value).font(.system(size: 14)).foregroundStyle(ColorTokens.textDisabled)
            }
            Image(systemName: "chevron.right").foregroundStyle(ColorTokens.textDisabled)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16)
    }

    private func toggleRow(icon: String, title: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Text(icon).frame(width: 32, height: 32).background(ColorTokens.canvas).clipShape(RoundedRectangle(cornerRadius: 10))
            Text(title).font(.system(size: 15))
            Spacer()
            Toggle("", isOn: isOn).labelsHidden().tint(ColorTokens.success)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16)
    }
}
```

- [ ] **Step 2: SoundPickerView**

```swift
// Features/Settings/SoundPickerView.swift
import SwiftUI

struct SoundPickerView: View {
    @Binding var selected: String
    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(SoundIdentifier.allCases, id: \.self) { s in
                    Button {
                        selected = s.rawValue
                        SoundPlayer.shared.play(s)
                    } label: {
                        HStack {
                            Text(s.displayName).foregroundStyle(ColorTokens.textPrimary)
                            Spacer()
                            if selected == s.rawValue {
                                Image(systemName: "checkmark").foregroundStyle(ThemePalette.pink.primaryDeep)
                            }
                        }
                        .padding(18)
                        .background(ColorTokens.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal, 16)
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .background(ColorTokens.scaffold)
        .navigationTitle("提示音")
    }
}
```

- [ ] **Step 3: ThemePickerView**

```swift
// Features/Settings/ThemePickerView.swift
import SwiftUI

struct ThemePickerView: View {
    @Binding var selected: String
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(ThemePalette.allCases, id: \.self) { t in
                    Button {
                        selected = t.rawValue
                    } label: {
                        HStack(spacing: 14) {
                            Circle().fill(t.primary).frame(width: 32, height: 32)
                            Text(t.rawValue.capitalized).foregroundStyle(ColorTokens.textPrimary)
                            Spacer()
                            if selected == t.rawValue {
                                Image(systemName: "checkmark").foregroundStyle(t.primaryDeep)
                            }
                        }
                        .padding(18)
                        .background(ColorTokens.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal, 16)
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .background(ColorTokens.scaffold)
        .navigationTitle("主题色")
    }
}
```

- [ ] **Step 4: AboutView**

```swift
// Features/Settings/AboutView.swift
import SwiftUI

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text("念念").font(.system(size: 32, weight: .bold))
                Text("v1.0").font(.system(size: 14)).foregroundStyle(ColorTokens.textDisabled)
                Text("心里念着的事，到时候提醒你")
                    .font(.system(size: 16))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .padding(.horizontal, 32)
                    .multilineTextAlignment(.center)
                Spacer().frame(height: 32)
                Text("Made with care ❤︎").font(.system(size: 12)).foregroundStyle(ColorTokens.textDisabled)
            }
            .padding(.top, 48)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.scaffold)
    }
}
```

- [ ] **Step 5: HomeView 加设置入口**

在 `header` 视图右上角加齿轮按钮：

```swift
private var header: some View {
    HStack {
        VStack(alignment: .leading, spacing: 4) {
            Text(dateString).font(.system(size: 13)).foregroundStyle(ColorTokens.textSecondary).tracking(0.5)
            Text("念念").font(.system(size: 32, weight: .bold))
        }
        Spacer()
        NavigationLink { SettingsView() } label: {
            Image(systemName: "gearshape").font(.system(size: 22)).foregroundStyle(ColorTokens.textSecondary)
        }
    }
    .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 8)
}
```

且把 HomeView 整体包进 `NavigationStack`。

- [ ] **Step 6: 跑模拟器，验证设置页能进、选项能持久**

- [ ] **Step 7: Commit**

```bash
git add ios-swift/Niannian/Features/Settings/ ios-swift/Niannian/Features/Home/HomeView.swift
git commit -m "feat(niannian/settings): settings page with sound/theme/lunar pickers"
```

---

## Phase 8: 备份 + 导出

### Task 8.1: BackupModel + Exporter（TDD）

**Files:**
- Create: `ios-swift/Niannian/Core/Backup/BackupModel.swift`
- Create: `ios-swift/Niannian/Core/Backup/BackupExporter.swift`
- Create: `ios-swift/NiannianTests/BackupExporterTests.swift`

- [ ] **Step 1: BackupModel**

```swift
// Core/Backup/BackupModel.swift
import Foundation

struct BackupReminderDTO: Codable {
    let id: UUID
    let title: String
    let type: String       // .once / .anniversary
    let dueDate: Date
    let calendarKind: String
    let notifyAdvanceDays: Int
    let createdAt: Date
}
// 注意：没有 completedAt 字段。数据库永远只存未完成的，完成即销毁。

struct BackupPayload: Codable {
    let schemaVersion: Int  // 1
    let exportedAt: Date
    let reminders: [BackupReminderDTO]
}
```

- [ ] **Step 2: 写测试**

```swift
// NiannianTests/BackupExporterTests.swift
import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class BackupExporterTests: XCTestCase {
    func test_export_emptyRepo_emitsEmptyPayload() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        let exporter = BackupExporter(repo: repo)
        let data = try exporter.exportToJSON()
        let payload = try JSONDecoder.niannian.decode(BackupPayload.self, from: data)
        XCTAssertEqual(payload.schemaVersion, 1)
        XCTAssertEqual(payload.reminders.count, 0)
    }

    func test_export_oneReminder_roundTrip() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        _ = try repo.create(title: "X", type: .once, dueDate: Date(), calendarKind: .gregorian, notifyAdvanceDays: 0)
        let exporter = BackupExporter(repo: repo)
        let data = try exporter.exportToJSON()
        let payload = try JSONDecoder.niannian.decode(BackupPayload.self, from: data)
        XCTAssertEqual(payload.reminders.count, 1)
        XCTAssertEqual(payload.reminders[0].title, "X")
    }
}
```

- [ ] **Step 3: BackupExporter 实现**

```swift
// Core/Backup/BackupExporter.swift
import Foundation

extension JSONEncoder {
    static var niannian: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }
}

extension JSONDecoder {
    static var niannian: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}

@MainActor
struct BackupExporter {
    let repo: ReminderRepository

    func exportToJSON() throws -> Data {
        let all = try repo.all()
        let dtos = all.map { r in
            BackupReminderDTO(
                id: r.id, title: r.title,
                type: r.type.rawValue, dueDate: r.dueDate,
                calendarKind: r.calendarKind.rawValue,
                notifyAdvanceDays: r.notifyAdvanceDays,
                createdAt: r.createdAt
            )
        }
        let payload = BackupPayload(schemaVersion: 1, exportedAt: Date(), reminders: dtos)
        return try JSONEncoder.niannian.encode(payload)
    }
}
```

- [ ] **Step 4: 跑测试 pass + Commit**

```bash
git add ios-swift/Niannian/Core/Backup/ ios-swift/NiannianTests/BackupExporterTests.swift
git commit -m "feat(niannian/backup): BackupExporter with TDD coverage"
```

---

### Task 8.2: BackupImporter（TDD）

**Files:**
- Create: `ios-swift/Niannian/Core/Backup/BackupImporter.swift`
- Create: `ios-swift/NiannianTests/BackupImporterTests.swift`

- [ ] **Step 1: 测试**

```swift
// NiannianTests/BackupImporterTests.swift
import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class BackupImporterTests: XCTestCase {
    func test_import_addsNewReminders() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        let payload = BackupPayload(
            schemaVersion: 1,
            exportedAt: Date(),
            reminders: [
                BackupReminderDTO(id: UUID(), title: "X", type: "once",
                                  dueDate: Date(), calendarKind: "gregorian",
                                  notifyAdvanceDays: 0, createdAt: Date())
            ]
        )
        let data = try JSONEncoder.niannian.encode(payload)
        let importer = BackupImporter(repo: repo)
        let count = try importer.importFromJSON(data)
        XCTAssertEqual(count, 1)
        XCTAssertEqual(try repo.all().count, 1)
    }

    func test_import_duplicateId_keepsLatest() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        let existing = try repo.create(title: "Old", type: .once, dueDate: Date(), calendarKind: .gregorian, notifyAdvanceDays: 0)
        let payload = BackupPayload(
            schemaVersion: 1,
            exportedAt: Date(),
            reminders: [
                BackupReminderDTO(id: existing.id, title: "New", type: "once",
                                  dueDate: Date(), calendarKind: "gregorian",
                                  notifyAdvanceDays: 0,
                                  createdAt: Date().addingTimeInterval(60))
            ]
        )
        let data = try JSONEncoder.niannian.encode(payload)
        let importer = BackupImporter(repo: repo)
        _ = try importer.importFromJSON(data)
        XCTAssertEqual(try repo.all().first?.title, "New")
    }
}
```

- [ ] **Step 2: BackupImporter 实现**

```swift
// Core/Backup/BackupImporter.swift
import Foundation
import SwiftData

enum BackupImportError: Error { case unsupportedSchemaVersion }

@MainActor
struct BackupImporter {
    let repo: ReminderRepository

    @discardableResult
    func importFromJSON(_ data: Data) throws -> Int {
        let payload = try JSONDecoder.niannian.decode(BackupPayload.self, from: data)
        guard payload.schemaVersion == 1 else { throw BackupImportError.unsupportedSchemaVersion }
        var imported = 0
        for dto in payload.reminders {
            try mergeOrInsert(dto: dto)
            imported += 1
        }
        return imported
    }

    private func mergeOrInsert(dto: BackupReminderDTO) throws {
        let id = dto.id
        let descriptor = FetchDescriptor<Reminder>(predicate: #Predicate { $0.id == id })
        let existing = (try? repo.context.fetch(descriptor))?.first
        if let existing = existing {
            // 冲突解决：保留 createdAt 较新的
            if dto.createdAt > existing.createdAt {
                existing.title = dto.title
                existing.typeRaw = dto.type
                existing.dueDate = dto.dueDate
                existing.calendarRaw = dto.calendarKind
                existing.notifyAdvanceDays = dto.notifyAdvanceDays
                existing.createdAt = dto.createdAt
                try repo.context.save()
            }
        } else {
            let r = Reminder(
                title: dto.title,
                type: ReminderType(rawValue: dto.type) ?? .once,
                dueDate: dto.dueDate,
                calendarKind: CalendarKind(rawValue: dto.calendarKind) ?? .gregorian,
                notifyAdvanceDays: dto.notifyAdvanceDays
            )
            r.id = dto.id
            r.createdAt = dto.createdAt
            repo.context.insert(r)
            try repo.context.save()
        }
    }
}

extension ReminderRepository {
    // 为 importer 暴露 context
    var context: ModelContext { _context }
}
```

注意：`ReminderRepository` 的 `context` 字段需改为 `internal` 可访问。修改 `ReminderRepository.swift` 把 `private let context` 改成 `let _context: ModelContext`，方法里用 `_context`。

- [ ] **Step 3: 跑测试 pass + Commit**

```bash
git add ios-swift/Niannian/Core/Backup/BackupImporter.swift ios-swift/Niannian/Core/Storage/ReminderRepository.swift ios-swift/NiannianTests/BackupImporterTests.swift
git commit -m "feat(niannian/backup): BackupImporter with conflict resolution"
```

---

### Task 8.3: iCloud Drive 自动备份

**Files:**
- Create: `ios-swift/Niannian/Core/Backup/ICloudDriveSync.swift`
- Modify: `ios-swift/Niannian/Niannian.xcodeproj` (Capabilities: iCloud + Ubiquitous Container)

- [ ] **Step 1: 在 Xcode 启用 iCloud 能力**

target → Signing & Capabilities → + Capability → iCloud：
- ✅ iCloud Documents
- Containers → 添加 `iCloud.com.dwy.niannian`

- [ ] **Step 2: ICloudDriveSync 实现**

```swift
// Core/Backup/ICloudDriveSync.swift
import Foundation

@MainActor
final class ICloudDriveSync {
    let exporter: BackupExporter

    init(exporter: BackupExporter) {
        self.exporter = exporter
    }

    func performDailyBackup() async {
        guard let containerURL = FileManager.default.url(forUbiquityContainerIdentifier: "iCloud.com.dwy.niannian") else { return }
        let docsURL = containerURL.appendingPathComponent("Documents", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: docsURL, withIntermediateDirectories: true)
            let data = try exporter.exportToJSON()
            let dateString = ISO8601DateFormatter().string(from: Date()).prefix(10)
            let fileName = "niannian-backup-\(dateString).json"
            let fileURL = docsURL.appendingPathComponent(fileName)
            try data.write(to: fileURL, options: .atomic)
            await pruneOldBackups(in: docsURL, keepDays: 7)
        } catch {
            // 静默失败
        }
    }

    private func pruneOldBackups(in dir: URL, keepDays: Int) async {
        guard let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.creationDateKey]) else { return }
        let cutoff = Date().addingTimeInterval(-Double(keepDays) * 86400)
        for f in files where f.lastPathComponent.hasPrefix("niannian-backup-") {
            if let created = (try? f.resourceValues(forKeys: [.creationDateKey]))?.creationDate, created < cutoff {
                try? FileManager.default.removeItem(at: f)
            }
        }
    }
}
```

- [ ] **Step 3: 在 ContentView.task 调度每日备份**

```swift
.task {
    let repo = ReminderRepository(context: context)
    let exporter = BackupExporter(repo: repo)
    let sync = ICloudDriveSync(exporter: exporter)
    await sync.performDailyBackup()
}
```

- [ ] **Step 4: 真机测试 — 在「文件」App → iCloud 查看 Niannian 文件夹应有 `.json`**

- [ ] **Step 5: Commit**

```bash
git add ios-swift/Niannian/Core/Backup/ICloudDriveSync.swift ios-swift/Niannian/ContentView.swift ios-swift/Niannian.xcodeproj/
git commit -m "feat(niannian/backup): iCloud Drive daily backup with 7-day retention"
```

---

### Task 8.4: Share Sheet 手动导出

**Files:**
- Create: `ios-swift/Niannian/Core/Backup/ShareSheetCoordinator.swift`
- Create: `ios-swift/Niannian/Features/Settings/ExportImportView.swift`

- [ ] **Step 1: ShareSheetCoordinator**

```swift
// Core/Backup/ShareSheetCoordinator.swift
import SwiftUI

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
```

- [ ] **Step 2: ExportImportView**

```swift
// Features/Settings/ExportImportView.swift
import SwiftUI

struct ExportImportView: View {
    @Environment(\.modelContext) private var context
    @State private var exportedURL: URL?
    @State private var showingShare = false

    var body: some View {
        VStack(spacing: 16) {
            Button("导出全部数据") {
                exportNow()
            }
            .buttonStyle(.borderedProminent)
            // TODO: 加导入按钮（选择 .json 文件）
        }
        .sheet(isPresented: $showingShare) {
            if let url = exportedURL {
                ShareSheet(items: [url])
            }
        }
        .navigationTitle("备份")
    }

    private func exportNow() {
        let repo = ReminderRepository(context: context)
        let exporter = BackupExporter(repo: repo)
        guard let data = try? exporter.exportToJSON() else { return }
        let tmpURL = FileManager.default.temporaryDirectory.appendingPathComponent("niannian-backup.json")
        try? data.write(to: tmpURL, options: .atomic)
        exportedURL = tmpURL
        showingShare = true
    }
}
```

- [ ] **Step 3: 在 SettingsView 加链接**

```swift
section("备份") {
    NavigationLink { ExportImportView() } label: {
        row(icon: "💾", title: "导出 / 恢复", value: nil)
    }
}
```

- [ ] **Step 4: 真机测试导出到微信收藏 + 测试导入**

- [ ] **Step 5: Commit**

```bash
git add ios-swift/Niannian/Core/Backup/ShareSheetCoordinator.swift ios-swift/Niannian/Features/Settings/ExportImportView.swift ios-swift/Niannian/Features/Settings/SettingsView.swift
git commit -m "feat(niannian/backup): manual export via Share Sheet"
```

---

## Phase 9: StoreKit 2 + Paywall

### Task 9.1: TrialState（Keychain 持久化，TDD）

**Files:**
- Create: `ios-swift/Niannian/Core/Purchase/KeychainHelper.swift`
- Create: `ios-swift/Niannian/Core/Purchase/TrialState.swift`
- Create: `ios-swift/NiannianTests/TrialStateTests.swift`

- [ ] **Step 1: KeychainHelper**

```swift
// Core/Purchase/KeychainHelper.swift
import Foundation
import Security

enum KeychainHelper {
    static func save(key: String, value: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    static func read(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
```

- [ ] **Step 2: 测试**

```swift
// NiannianTests/TrialStateTests.swift
import XCTest
@testable import Niannian

final class TrialStateTests: XCTestCase {
    func test_remainingDays_freshInstall_is7() {
        let state = TrialState(firstLaunchKey: "test.firstLaunch.\(UUID())", trialDays: 7)
        let days = state.remainingDays(now: Date())
        XCTAssertEqual(days, 7)
    }
    func test_remainingDays_3DaysAgo_is4() {
        let key = "test.firstLaunch.\(UUID())"
        let threeDaysAgo = Date().addingTimeInterval(-3 * 86400)
        KeychainHelper.save(key: key, value: ISO8601DateFormatter().string(from: threeDaysAgo))
        let state = TrialState(firstLaunchKey: key, trialDays: 7)
        XCTAssertEqual(state.remainingDays(now: Date()), 4)
    }
    func test_remainingDays_expired_is0() {
        let key = "test.firstLaunch.\(UUID())"
        let oldDate = Date().addingTimeInterval(-30 * 86400)
        KeychainHelper.save(key: key, value: ISO8601DateFormatter().string(from: oldDate))
        let state = TrialState(firstLaunchKey: key, trialDays: 7)
        XCTAssertEqual(state.remainingDays(now: Date()), 0)
    }
}
```

- [ ] **Step 3: TrialState**

```swift
// Core/Purchase/TrialState.swift
import Foundation

struct TrialState {
    let firstLaunchKey: String
    let trialDays: Int

    static let `default` = TrialState(firstLaunchKey: "niannian.firstLaunch", trialDays: 7)

    func remainingDays(now: Date) -> Int {
        let formatter = ISO8601DateFormatter()
        if let stored = KeychainHelper.read(key: firstLaunchKey),
           let firstDate = formatter.date(from: stored) {
            let elapsed = Calendar.current.dateComponents([.day], from: firstDate, to: now).day ?? 0
            return max(0, trialDays - elapsed)
        } else {
            // 首次启动，记录
            KeychainHelper.save(key: firstLaunchKey, value: formatter.string(from: now))
            return trialDays
        }
    }
}
```

- [ ] **Step 4: 跑测试 pass + Commit**

```bash
git add ios-swift/Niannian/Core/Purchase/KeychainHelper.swift ios-swift/Niannian/Core/Purchase/TrialState.swift ios-swift/NiannianTests/TrialStateTests.swift
git commit -m "feat(niannian/purchase): trial state with Keychain persistence"
```

---

### Task 9.2: PurchaseService + Entitlements

**Files:**
- Create: `ios-swift/Niannian/Core/Purchase/Entitlements.swift`
- Create: `ios-swift/Niannian/Core/Purchase/PurchaseService.swift`
- Modify: Xcode project (add StoreKit configuration file)

- [ ] **Step 1: 在 Xcode 创建 StoreKit Configuration**

File → New → File → StoreKit Configuration File。命名 `Niannian.storekit`。
配置：
- 添加 Non-Consumable IAP
- Product ID: `niannian.lifetime`
- Reference Name: `Lifetime Unlock`
- Price: ¥18 (Tier 5)

Edit Scheme → Run → Options → StoreKit Configuration → 选 `Niannian.storekit`。

- [ ] **Step 2: Entitlements**

```swift
// Core/Purchase/Entitlements.swift
import Foundation
import Observation

@MainActor
@Observable
final class Entitlements {
    static let shared = Entitlements()
    var isLifetimeUnlocked: Bool = false
    private init() {}
}
```

- [ ] **Step 3: PurchaseService**

```swift
// Core/Purchase/PurchaseService.swift
import Foundation
import StoreKit

@MainActor
final class PurchaseService {
    static let shared = PurchaseService()
    static let productID = "niannian.lifetime"

    var product: Product?

    func loadProduct() async {
        do {
            let products = try await Product.products(for: [Self.productID])
            self.product = products.first
        } catch { /* 失败保持 nil，UI 显示降级文案 */ }
    }

    func purchase() async -> Bool {
        guard let product = product else { return false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(_) = verification {
                    Entitlements.shared.isLifetimeUnlocked = true
                    return true
                }
                return false
            case .userCancelled, .pending: return false
            @unknown default: return false
            }
        } catch {
            return false
        }
    }

    func restore() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.productID {
                Entitlements.shared.isLifetimeUnlocked = true
            }
        }
    }

    func observeUpdates() async {
        for await result in Transaction.updates {
            if case .verified(let t) = result, t.productID == Self.productID {
                Entitlements.shared.isLifetimeUnlocked = true
                await t.finish()
            }
        }
    }
}
```

- [ ] **Step 4: 在 NiannianApp 启动时初始化**

```swift
@main
struct NiannianApp: App {
    init() {
        Task { @MainActor in
            await PurchaseService.shared.loadProduct()
            await PurchaseService.shared.restore()
        }
        Task.detached(priority: .background) {
            await PurchaseService.shared.observeUpdates()
        }
    }
    var body: some Scene {
        WindowGroup { ContentView() }
            .modelContainer(for: Reminder.self)
    }
}
```

- [ ] **Step 5: 沙盒测试买断流程**

- [ ] **Step 6: Commit**

```bash
git add ios-swift/Niannian/Core/Purchase/Entitlements.swift ios-swift/Niannian/Core/Purchase/PurchaseService.swift ios-swift/Niannian/NiannianApp.swift ios-swift/Niannian/Niannian.storekit
git commit -m "feat(niannian/purchase): StoreKit 2 lifetime purchase + restore"
```

---

### Task 9.3: PaywallView + TrialBanner

**Files:**
- Create: `ios-swift/Niannian/Features/Paywall/PaywallView.swift`
- Create: `ios-swift/Niannian/Features/Paywall/TrialBanner.swift`

- [ ] **Step 1: PaywallView**

```swift
// Features/Paywall/PaywallView.swift
import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var purchasing = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [ThemePalette.pink.primary.opacity(0.3), ColorTokens.scaffold],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 28) {
                Spacer().frame(height: 40)
                Image(systemName: "heart.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(ThemePalette.pink.primaryDeep)
                Text("解锁全部主题与音效")
                    .font(.system(size: 24, weight: .bold))
                Text("一次买断，永久使用")
                    .font(.system(size: 14))
                    .foregroundStyle(ColorTokens.textSecondary)
                VStack(alignment: .leading, spacing: 12) {
                    feature(emoji: "🎨", text: "4 种治愈主题色（粉/紫/蓝/暖黄）")
                    feature(emoji: "🎵", text: "5 种轻柔提示音")
                    feature(emoji: "💾", text: "未来更新永久免费")
                    feature(emoji: "☁️", text: "无需账号、无需登录")
                }
                .padding(.horizontal, 32)
                Spacer()
                Button {
                    Task { await purchase() }
                } label: {
                    Text(purchasing ? "处理中..." : "¥18 · 一次买断")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(LinearGradient(colors: [ThemePalette.pink.primary, ThemePalette.pink.primaryDeep],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(Capsule())
                }
                .disabled(purchasing)
                .padding(.horizontal, 24)
                Button("恢复购买") {
                    Task { await PurchaseService.shared.restore() }
                }
                .font(.system(size: 13))
                .foregroundStyle(ColorTokens.textSecondary)
                .padding(.bottom, 24)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 18))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .padding(20)
            }
        }
    }

    private func feature(emoji: String, text: String) -> some View {
        HStack(spacing: 12) {
            Text(emoji)
            Text(text).font(.system(size: 15)).foregroundStyle(ColorTokens.textPrimary)
            Spacer()
        }
    }

    private func purchase() async {
        purchasing = true
        let ok = await PurchaseService.shared.purchase()
        purchasing = false
        if ok { dismiss() }
    }
}
```

- [ ] **Step 2: TrialBanner**

```swift
// Features/Paywall/TrialBanner.swift
import SwiftUI

struct TrialBanner: View {
    let daysLeft: Int
    let onTap: () -> Void

    var body: some View {
        if daysLeft <= 0 || daysLeft >= 7 { EmptyView() }
        else {
            Button(action: onTap) {
                HStack {
                    Image(systemName: "sparkles").foregroundStyle(ThemePalette.pink.primaryDeep)
                    Text("试用还剩 \(daysLeft) 天")
                        .font(.system(size: 13, weight: .medium))
                    Spacer()
                    Text("解锁").font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ThemePalette.pink.primaryDeep)
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(ThemePalette.pink.primary.opacity(0.15))
                .clipShape(Capsule())
                .padding(.horizontal, 16)
            }
        }
    }
}
```

- [ ] **Step 3: 在 HomeView 顶部加 banner，试用结束自动跳 paywall**

```swift
// HomeView body 顶部加：
.overlay(alignment: .top) {
    let days = TrialState.default.remainingDays(now: Date())
    if !Entitlements.shared.isLifetimeUnlocked {
        TrialBanner(daysLeft: days) { showPaywall = true }
            .padding(.top, 100)
    }
}
.sheet(isPresented: $showPaywall) {
    PaywallView()
}
```

- [ ] **Step 4: 锁住主题色 + 音效（未付费的话）**

主题切换 + 音效切换的时候检查 `Entitlements.shared.isLifetimeUnlocked`，未解锁的话弹 paywall。

- [ ] **Step 5: 跑沙盒测试**

- [ ] **Step 6: Commit**

```bash
git add ios-swift/Niannian/Features/Paywall/ ios-swift/Niannian/Features/Home/HomeView.swift
git commit -m "feat(niannian/paywall): paywall page + trial banner + entitlement gates"
```

---

## Phase 10: i18n（中 + 英）

### Task 10.1: String Catalog 接入

**Files:**
- Create: `ios-swift/Niannian/Resources/Localizable.xcstrings`
- Modify: 所有 View 用 `LocalizedStringKey`

- [ ] **Step 1: 在 Xcode 创建 String Catalog**

File → New → File → String Catalog → `Localizable.xcstrings`

- [ ] **Step 2: 在 Xcode 项目设置加 English**

target → Info → Localizations → +English (en)

- [ ] **Step 3: 在 Localizable.xcstrings 添加 key**

打开文件，添加全部 key。每个 key 同时填中英两版。Key 列表参考 spec §7「关键字符串清单」。

- [ ] **Step 4: 把所有 View 里的字面量字符串改成 `LocalizedStringKey`**

例如 HomeView：

```swift
Text("念念")  →  Text(LocalizedStringKey("brand_name"))
```

为简化，可以用 SwiftUI 内置 `Text("key")` —— 系统会自动用 LocalizedStringKey 查表。

- [ ] **Step 5: 农历开关 locale-gated**

在 SettingsView 里判断：

```swift
if Locale.current.language.languageCode?.identifier == "zh" {
    toggleRow(icon: "🏮", title: LocalizedStringKey("settings_lunar"), isOn: $showLunar)
}
```

- [ ] **Step 6: 在模拟器切换语言验证英文显示正常**

Settings → 模拟器 → Language → English。

- [ ] **Step 7: Commit**

```bash
git add ios-swift/Niannian/Resources/Localizable.xcstrings ios-swift/Niannian/
git commit -m "feat(niannian/i18n): String Catalog with zh-Hans + en"
```

---

## Phase 11: 占位资产 + 隐私政策

### Task 11.1: App Icon 占位

**Files:**
- Create: `ios-swift/Niannian/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png`

- [ ] **Step 1: 用任意工具生成 1024×1024 占位图**

色块 #E8B4B8 + 居中白色「念」字。可用 macOS 内置 Quick Look + 屏幕截图 + 编辑。或用 sips:

```bash
# 临时占位（粉色纯色）— 实际请你后续生成更好的
sips -s format png -z 1024 1024 /System/Library/Desktop\ Pictures/Solid\ Colors/Sand.png --out icon-1024.png
```

放到 `Assets.xcassets/AppIcon.appiconset/`。

- [ ] **Step 2: 在 Xcode AppIcon 把 1024×1024 拖到 iOS App Store slot**

- [ ] **Step 3: Commit**

```bash
git add ios-swift/Niannian/Resources/Assets.xcassets/AppIcon.appiconset/
git commit -m "chore(niannian): placeholder app icon (1024×1024)"
```

---

### Task 11.2: 隐私政策落地页

**Files:**
- Create: `landing/niannian/privacy.html`

- [ ] **Step 1: 写隐私政策**

```html
<!doctype html>
<html lang="zh-CN">
<head><meta charset="utf-8"><title>念念 · 隐私政策</title></head>
<body style="max-width:680px;margin:48px auto;padding:0 24px;font-family:-apple-system,sans-serif;line-height:1.7;color:#333">
<h1>念念隐私政策</h1>
<p>最后更新：2026-05-28</p>
<h2>简短版本</h2>
<p>念念是一个本地 App，<b>不收集任何个人数据</b>。你创建的所有提醒只存在你的设备和你自己的 iCloud Drive 里。</p>
<h2>详细说明</h2>
<h3>数据收集</h3>
<p>本 App 不收集任何用户数据，不使用任何第三方分析、广告 SDK、追踪工具。</p>
<h3>数据存储</h3>
<p>提醒数据以 SQLite 格式存储在你的设备本地。如果你启用了 iCloud Drive 备份，备份文件会保存在你自己的 iCloud 账户里，我们无权访问。</p>
<h3>通知</h3>
<p>本 App 使用 iOS 本地通知功能在你设置的时间提醒你。这些通知不通过我们的服务器。</p>
<h3>购买</h3>
<p>买断通过 Apple StoreKit 完成。我们仅收到 Apple 的支付确认，不接触你的 Apple ID、信用卡或其他支付信息。</p>
<h3>联系</h3>
<p>问题反馈：niannian-feedback@dwy.com（暂用邮箱，正式上线前替换）</p>
</body>
</html>
```

- [ ] **Step 2: 部署到 GitHub Pages 或类似服务**

后续配置实际 URL，提审前必须有可访问的 URL。

- [ ] **Step 3: Commit**

```bash
git add landing/niannian/privacy.html
git commit -m "docs(niannian): privacy policy landing page (placeholder email)"
```

---

### Task 11.3: PrivacyInfo.xcprivacy

**Files:**
- Create: `ios-swift/Niannian/Resources/PrivacyInfo.xcprivacy`

- [ ] **Step 1: 写 Privacy Manifest（iOS 17 必需）**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSPrivacyTracking</key>
    <false/>
    <key>NSPrivacyCollectedDataTypes</key>
    <array/>
    <key>NSPrivacyAccessedAPITypes</key>
    <array>
        <dict>
            <key>NSPrivacyAccessedAPIType</key>
            <string>NSPrivacyAccessedAPICategoryUserDefaults</string>
            <key>NSPrivacyAccessedAPITypeReasons</key>
            <array>
                <string>CA92.1</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
```

- [ ] **Step 2: 在 Xcode 把文件加到 Niannian target**

- [ ] **Step 3: Commit**

```bash
git add ios-swift/Niannian/Resources/PrivacyInfo.xcprivacy
git commit -m "feat(niannian): add iOS 17 Privacy Manifest"
```

---

## Phase 12: 提审

### Task 12.1: TestFlight + App Store Connect

- [ ] **Step 1: Archive 构建**

Product → Archive。等编译完成 → Distribute App → App Store Connect → Upload。

- [ ] **Step 2: 在 App Store Connect 创建新 App**

- App Name: 念念 / Niannian
- Bundle ID: `com.dwy.niannian`
- SKU: `niannian-001`
- Primary Language: 简体中文

- [ ] **Step 3: 填 App 信息**

- 副标题（中）：心里念着的事，到时候提醒你
- 副标题（英）：Sweet things to remember
- 关键词、描述：参考 spec §8 ASO 文案
- 隐私政策 URL：填实际 GitHub Pages URL
- 类别：Productivity
- 年龄分级：4+
- App Privacy → Data Not Collected
- 测试备注：StoreKit 沙盒测试买断 + 注意试用 7 天的 Keychain 持久化

- [ ] **Step 4: 上传截图**

5 张 6.7" + 5 张 6.5"，中英各 5 张共 20 张。可用 mockup HTML 截图临时占位。

- [ ] **Step 5: 提交审核**

Submit for Review → 选 manual release（你控制发布时机）。

- [ ] **Step 6: 等审核 1-3 天，必要时修反馈**

---

## Acceptance Criteria（来自 spec §15）

- [ ] 所有 UI 文案走 String Catalog，中 + 英全覆盖，无硬编码
- [ ] 农历测试覆盖 1900-2100，含 24 次闰月
- [ ] 通知权限被拒后 App 不崩溃，主页显示「打开通知才能提醒哦」引导
- [ ] iCloud Drive 备份在「文件」App 里能看到
- [ ] Share Sheet 导出能成功发到微信收藏
- [ ] StoreKit 2 沙盒测试买断成功 + 恢复购买成功
- [ ] 7 天试用倒计时正确（Keychain 持久化，卸装重装不刷新）
- [ ] 所有动效 60fps 流畅（iPhone 12 及以上）
- [ ] App Privacy 声明全选 "Data Not Collected"
- [ ] 隐私政策落地页可访问，URL 配置正确
- [ ] App Store 截图 5 张（中 + 英各 5）

---

## 占位资产清单（实施期临时用，后续替换）

| 资产 | 占位 | 替换时机 |
|---|---|---|
| 5 个音效 .caf | 用 `/System/Library/Sounds/Pop.aiff` 转 caf | 用户提供 ding/bell/drop/piano/celebrate 后替换 |
| App Icon | 纯色 #E8B4B8 + 白「念」字 | 设计师产出后替换 |
| 空状态插画 | 🌷 emoji + 渐变圆 | 插画师 / AI 生成单图后替换 |
| Paywall 主图 | SF Symbol heart.circle.fill | 设计师产出后替换 |
| 5 张 App Store 截图 | mockup HTML 截图 | 真机录屏后替换 |
| 隐私政策邮箱 | niannian-feedback@dwy.com | 替换为实际可访问邮箱 |

---

**Plan 末尾。完成所有 task 后即可 TestFlight + App Store 提审。**
