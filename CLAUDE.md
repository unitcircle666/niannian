# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目定位

念念（Niannian）—— 面向 18-35 岁女性的极简单事提醒 App。iOS 17+ 原生 SwiftUI / SwiftData。Bundle ID `com.dwy.niannian`。

## 核心哲学：完成即销毁（任何改动都要遵守）

**勾选完成 = 立即硬删除；滑动删除 = 立即硬删除。无回收站、无撤销、无「已完成」列表、无任何累计统计 / 成就。**

具体约束：

- `Reminder` 模型**没有** `completedAt` / `isCompleted` 字段，且不许加。数据库里只存在「未完成」的提醒。
- 任何完成 / 删除入口都必须走 `ReminderRepository.delete(_:)`（`Niannian/Core/Storage/ReminderRepository.swift:38`），不要新建「软删除」「归档」「撤销」分支。
- 不要加：完成统计、徽章、连续打卡、"今日完成 N 件" Toast、撤销 banner、回收站、已完成 Tab。这类需求即使用户口头提，也先确认是否真的要破坏哲学。

完整规则见 `docs/design.md` §1 与 §2「排除清单」。

## 构建 / 测试命令

`.xcodeproj` 是 git-ignored，**首次 clone 或拉新代码后必须先生成项目**：

```bash
brew install xcodegen          # 一次性
make generate                  # xcodegen + scripts/postgenerate.sh (StoreKit scheme 注入)
make build                     # Niannian target，无签名
make test-build                # NiannianTests target 编译
make clean                     # 删 build/ 与 .xcodeproj/
```

跑测试（需要 iOS Simulator runtime）：

```bash
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' test
```

单测试用例：在上面命令尾部加 `-only-testing:NiannianTests/LunarConverterTests/testKnownDate2024`。

## 项目生成机制（重要）

`project.yml` → `xcodegen generate` → `Niannian.xcodeproj`，然后 `scripts/postgenerate.sh` 用 Python 把 `Niannian.storekit` 的 `StoreKitConfigurationFileReference` 注入到 `Niannian.xcscheme` 的 `<LaunchAction>` 里（xcodegen 不支持这个 scheme 字段）。

- 修改 target / source / 配置 → 改 `project.yml`，**不要手改 `.xcodeproj`**（会被覆盖）。
- 改 scheme 上 xcodegen 不支持的字段 → 改 `scripts/postgenerate.sh`，保持脚本幂等。
- 重新生成后 IDE 里的 in-flight Xcode buffer 会失效，重开 `Niannian.xcodeproj` 即可。

## 架构地图

源码在 `Niannian/`，按 Feature × Core 两轴切分：

```
Niannian/
├── NiannianApp.swift            // @main · 启动 PurchaseService.loadProduct/restore/observeUpdates · 注入 .modelContainer(for: Reminder.self)
├── ContentView.swift            // 根视图
├── Features/{Home,Compose,Settings,Paywall}/   // UI + @Observable ViewModel
└── Core/
    ├── Storage/                 // Reminder (@Model) · ReminderRepository (CRUD facade) · CalendarKind · ReminderType
    ├── LunarCalendar/           // LunarConverter · NextOccurrenceCalculator · DaysUntil
    ├── Notifications/           // UNUserNotificationCenter 封装
    ├── Haptics/                 // UIImpactFeedbackGenerator 5 档：soft / light / medium / rigid / success
    ├── Sound/                   // AVAudioPlayer + 5 个 .caf
    ├── Purchase/                // StoreKit 2 单 SKU + Keychain 试用计时
    ├── Backup/                  // JSON export + iCloud Drive Ubiquitous + Share Sheet import/export
    └── Theme/                   // 4 主题色 token
```

数据流：`HomeView` → `HomeViewModel.reload()` → `ReminderRepository.all()` → `NextOccurrenceCalculator.next(...)` 给每条算下一次发生时间 → 按 today/tomorrow/thisWeek/upcoming 分组写回 `grouped`。

### 关键技术约束

- **SwiftData 是唯一持久层**。`@MainActor` 修饰所有访问 `ModelContext` 的代码（参见 `ReminderRepository`、`BackupExporter`、`ICloudDriveSync`）。
- **农历用 `Calendar(identifier: .chinese)` 原生 API**（`NextOccurrenceCalculator.nextLunarAnniversary`）。**不要引第三方农历库**。闰月处理是核心边界，改动必须跑 `NiannianTests/LunarConverterTests.swift` 与 `NextOccurrenceCalculatorTests.swift`。
- **StoreKit 2 单 SKU**：`PurchaseService.productID = "niannian.lifetime"`。`Entitlements.shared` 是 `@Observable` 单例，UI 读 `isLifetimeUnlocked`。
- **试用首启时间存 Keychain**（`TrialState.firstLaunchKey = "niannian.firstLaunch"`），卸装重装不重置 —— 不要改成 `UserDefaults`，会让用户薅羊毛。
- **iCloud Drive 容器 ID 写死**：`iCloud.com.dwy.niannian`（`ICloudDriveSync.containerID`）。改了 entitlement 要同步改这里。
- **状态管理统一用 iOS 17 `@Observable` macro + `@MainActor`**，不要混用 `ObservableObject / @StateObject / @Published`。
- **动效统一 `.spring(response: 0.4, dampingFraction: 0.7)`**，不要用 `.easeInOut`。
- **i18n 走 String Catalog**（`Niannian/Resources/Localizable.xcstrings`）。Key 用 `snake_case`（例 `home_empty_line1`）。**禁止硬编码 UI 文案**。品牌名「念念 / Niannian」在中英文环境各自显示。

## MVP 范围外（不要主动加）

`docs/design.md` §2 已明确排除：搜索 · 多列表 · 子任务 · 自定义重复 RRULE · 备注/富文本/图片 · CloudKit 实时同步 · Widget · Apple Watch / Live Activity · AI · 优先级 · 任何完成统计。

用户提需求时如果落在这堆里，先指出冲突再决定怎么做，不要默默写代码。

## 测试

`NiannianTests/` 覆盖：

- `LunarConverterTests` / `NextOccurrenceCalculatorTests` —— 农历 1900-2100 + 闰月跨年边界（≥30 条）
- `ReminderRepositoryTests` —— CRUD（注意硬删除路径）
- `HomeViewModelTests` —— 分组逻辑（注入 `now` closure，不要用 `Date()`）
- `ComposeViewModelTests` · `TrialStateTests` · `BackupExporterTests` · `BackupImporterTests` · `DaysUntilTests`

写新业务逻辑时，遵循已有模式：把"现在"作为依赖注入（`now: @escaping () -> Date = { Date() }`），方便单测固定时间。

## 资源与上架

- `Niannian/Resources/Sounds/` 当前是占位（1KB 静默 caf）。替换为真实音效时保持 5 个文件名：`ding.caf / bell.caf / drop.caf / piano.caf / celebrate.caf`。
- App Store 提审清单 / 双语 metadata 在 `AppStoreMetadata/`，照 `AppStoreMetadata/SUBMISSION_CHECKLIST.md` 走。
- 隐私政策落地页 `landing/privacy.html`，部署到公开 URL 后填到 ASC。
- App Privacy 必须全选 `Data Not Collected`（本地存储 + 用户自己的 iCloud，不收集任何东西）。
