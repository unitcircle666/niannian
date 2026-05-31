# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目定位

念念（Niannian）—— 面向追求极简的轻度使用者（年轻女性 / 学生 / 极简主义者）的单事提醒 App。视觉中性克制，不走少女风（见「视觉调性」节）。iOS 17+ 原生 SwiftUI / SwiftData。Bundle ID `com.dwy.niannian`。

## 核心哲学：完成即销毁（任何改动都要遵守）

**勾选完成 = 立即硬删除；滑动删除 = 立即硬删除。无回收站、无撤销、无「已完成」列表、无任何累计统计 / 成就。**

具体约束：

- `Reminder` 模型**没有** `completedAt` / `isCompleted` 字段，且不许加。数据库里只存在「未完成」的提醒。
- 任何完成 / 删除入口都必须走 `ReminderRepository.delete(_:)`（`Niannian/Core/Storage/ReminderRepository.swift:38`），不要新建「软删除」「归档」「撤销」分支。
- 不要加：完成统计、徽章、连续打卡、"今日完成 N 件" Toast、撤销 banner、回收站、已完成 Tab。这类需求即使用户口头提，也先确认是否真的要破坏哲学。

完整规则见 `docs/design.md` §1 与 §2「排除清单」。

## 视觉调性：默认中性极简，浪漫风随主题（任何 UI 改动都要遵守）

目标用户含学生 / 极简主义者，**默认不做少女浪漫风**；但保留「花主题」让喜欢的用户主动开启。约束：

- **默认主题天青**（清新冷蓝 `blue`）。配色已整体提亮：亮冷白底（`ColorTokens.scaffold = 0xF4FAFE`）+ 提纯 accent + 冷调文字，避免「灰蒙蒙」。石青 `slate` 为可选中性主题；粉 / 紫 / 暖黄为可选装饰 / 暖色主题。默认主题须保持冷静中性、明亮干净，不用浓彩 / 少女色。
- **accent 一律跟随当前主题**，禁止任何视图硬编码 `ThemePalette.pink`（旧代码多处犯此错，改到哪里顺手修哪里）。
- **浪漫 / 少女装饰跟随主题**：花瓣 confetti、郁金香、心形、🎂 等**视觉**装饰默认（中性主题）不显示，仅当用户选择 `isDecorative` 主题（当前仅 `pink`）时启用。判断一律走 `ThemePalette.isDecorative`，不要写死主题名。
- **完成 / 删除反馈默认走「清爽消散」**；仅 `isDecorative` 主题下回归花瓣庆祝。与「完成即销毁」的克制一致。
- **文案统一中性**：i18n 字符串**不**跟主题切换，去撒娇措辞和装饰 emoji（「心事」「Sweet」「Made with care ❤︎」「🌸」）。
- **保留**：圆角 / 留白 / 低饱和 —— 这是中性极简语言，不是女性化，不用改。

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
    ├── Backup/                  // JSON export + Share Sheet import/export（纯本地，无 iCloud）
    └── Theme/                   // 5 主题色 token（天青 blue 默认，已整体提亮）· isDecorative 装饰开关
```

数据流：`HomeView` → `HomeViewModel.reload()` → `ReminderRepository.all()` → `NextOccurrenceCalculator.next(...)` 给每条算下一次发生时间 → 按 today/tomorrow/thisWeek/upcoming 分组写回 `grouped`。

### 关键技术约束

- **SwiftData 是唯一持久层**。`@MainActor` 修饰所有访问 `ModelContext` 的代码（参见 `ReminderRepository`、`BackupExporter`）。
- **农历用 `Calendar(identifier: .chinese)` 原生 API**（`NextOccurrenceCalculator.nextLunarAnniversary`）。**不要引第三方农历库**。闰月处理是核心边界，改动必须跑 `NiannianTests/LunarConverterTests.swift` 与 `NextOccurrenceCalculatorTests.swift`。
- **StoreKit 2 单 SKU**：`PurchaseService.productID = "niannian.lifetime"`。`Entitlements.shared` 是 `@Observable` 单例，UI 读 `isLifetimeUnlocked`。
- **试用首启时间存 Keychain**（`TrialState.firstLaunchKey = "niannian.firstLaunch"`），卸装重装不重置 —— 不要改成 `UserDefaults`，会让用户薅羊毛。
- **备份纯本地**：导出 JSON 经 Share Sheet 给用户自己保存，导入走 `fileImporter`。**不接 iCloud / CloudKit**（已移除），entitlements 不含任何 iCloud 配置。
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

- `Niannian/Resources/Sounds/` 的 5 个 `.caf`（`ding / bell / drop / piano / celebrate`）由 `scripts/generate_sounds.py` 纯 Python 标准库合成（无第三方依赖、无版权问题），`make sounds` 重新生成；调音色改对应 `make_*()` 函数后重跑。**替换为外部素材时保持这 5 个文件名不变**（`SoundPlayer.play()` 按名加载，`SoundIdentifier.fileName` 写死）。
- App Store 提审清单 / 双语 metadata 在 `AppStoreMetadata/`，照 `AppStoreMetadata/SUBMISSION_CHECKLIST.md` 走。
- 隐私政策落地页 `landing/privacy.html`，部署到公开 URL 后填到 ASC。
- App Privacy：除崩溃诊断外全选 `Data Not Collected`。崩溃上报经 Sentry（单 SDK，`Niannian/Core/CrashReporting/`），申报 `Crash Data` + `Other Diagnostic Data`（Not Linked、不用于 tracking），默认开、设置「诊断」可关、首启 Guide 同意后才初始化。**绝不上报提醒内容**（`sendDefaultPii=false`、无面包屑）。详见 `docs/superpowers/specs/2026-05-31-crash-reporting-integration-design.md`。
