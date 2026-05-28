# 念念 · MVP v1.0 设计文档

- 日期：2026-05-28
- 状态：Draft v1（占位资产待替换）
- Bundle ID：`com.dwy.niannian`
- 仓库位置：`/Users/chances/WebstormProjects/timer/ios-swift/`（与 Flutter 旧代码并存）

---

## 1. 产品定位

**念念（Niannian）** —— 心里念着的事，到时候提醒你。

| 维度 | 内容 |
|---|---|
| 一句话品牌 | 你心里的事，我替你记着 |
| 英文 | Sweet things to remember |
| 目标用户 | 18-35 岁女性，对视觉 / 动效 / 触感敏感 |
| 核心场景 | ① 今天有事怕忘（单事提醒）② 家人朋友生日纪念日（年度提醒） |
| 不服务的场景 | 深度任务管理、习惯打卡、团队协作、跨日规划、AI 工作流 |
| 差异化 | 竞品卖功能，念念卖**情绪价值** = 美学 + 动效 + 音效 + 触感 |

### 核心哲学：完成即销毁，无回收站

- **勾选完成 = 立即硬删除**（伴随退出动效 + 花瓣 + Toast）
- **滑动删除 = 立即硬删除**
- **没有「已完成」区，没有回收站，没有撤销**
- 目的：**没有记忆负担，完成就放下，释放大脑**
- 取舍：接受误操作丢失的小概率成本，换取每天打开 App 时心理零负担

这条哲学约束所有功能设计 —— 任何「保留历史 / 完成统计 / 任务数累计 / 成就徽章」的功能都违背它，不做。

**为什么从 Timer 转型**：Timer 原定位「跨平台 Things 3」复杂度高、目标用户偏理工男、视觉上无法做到柔软治愈。换赛道做女性向极简提醒，差异化更清晰、MVP 上架更快。

---

## 2. MVP v1.0 功能范围

### 包含

| 模块 | 内容 |
|---|---|
| 单事提醒 | 标题 ≤ 30 字 · 日期 · 时间 · 本地通知 · 完成 / 未完成 |
| 年度纪念日 | 标题 · 公历或农历日期 · 当天 9:00 提醒 · 可选「提前 3 天」 |
| 主页 | 一列时间序混排：今天 / 明天 / 本周 / 即将到来（无「已完成」区）|
| 新建 | 主页右下浮动 + 按钮 → 底部 sheet 表单 |
| 完成态 | 勾选 → 退出动效（卡片下沉淡出 + 花瓣飞起）+ 叮咚 + Toast「已放下一件心事 🌸」→ **立即硬删除** |
| 删除态 | 长按或左滑 → 删除选项 → 立即硬删除（无回收站，无撤销）|
| 数据备份 | iCloud Drive 每日自动 + Share Sheet 手动导出 |
| 设置 | 提示音 · 触感 · 主题色（粉/紫/蓝/暖黄）· 深色模式 · 关于 · 解锁购买 · 写信 |
| i18n | 中文 + 英文（String Catalog） |
| 付费 | ¥18 / $2.99 一次买断（StoreKit 2 单 SKU），7 天免费试用 |

### 排除（明确不做）

- ❌ 多列表 / 标签 / 分组 / 文件夹
- ❌ 子任务 / 嵌套
- ❌ 重复任务（每天 / 每周 / 自定义 RRULE）—— 只有「一次性」和「每年生日」
- ❌ 搜索
- ❌ 备注 / 富文本 / 图片
- ❌ 多设备实时同步（推迟到 v1.1 用 iCloud CloudKit）
- ❌ AI（推迟到 v1.2）
- ❌ Widget（推迟到 v1.1）
- ❌ Apple Watch / Lock Screen Live Activity（推迟到 v1.2）
- ❌ 优先级 / 自定义排序 / 历史归档
- ❌ 服务端、登录、账号系统（极简不需要）
- ❌ **回收站 / 撤销 / 已完成记录**（核心哲学，见 §1）
- ❌ 完成统计 / 累计成就 / 徽章 / "今日完成 N 件"（违背"释放大脑"）

---

## 3. 数据模型

```swift
import SwiftData

@Model
final class Reminder {
    @Attribute(.unique) var id: UUID
    var title: String                // ≤ 30 字
    var typeRaw: String              // ReminderType.rawValue
    var dueDate: Date                // .once 是具体日期+时间；.anniversary 是「年月日」起点
    var calendarRaw: String          // CalendarKind.rawValue
    var notifyAdvanceDays: Int       // 0 = 当天；3 = 提前 3 天
    var createdAt: Date

    var type: ReminderType {
        get { ReminderType(rawValue: typeRaw) ?? .once }
        set { typeRaw = newValue.rawValue }
    }
    var calendarKind: CalendarKind {
        get { CalendarKind(rawValue: calendarRaw) ?? .gregorian }
        set { calendarRaw = newValue.rawValue }
    }

    init(title: String, type: ReminderType, dueDate: Date,
         calendarKind: CalendarKind = .gregorian,
         notifyAdvanceDays: Int = 0) {
        self.id = UUID()
        self.title = title
        self.typeRaw = type.rawValue
        self.dueDate = dueDate
        self.calendarRaw = calendarKind.rawValue
        self.notifyAdvanceDays = notifyAdvanceDays
        self.createdAt = Date()
    }
}

enum ReminderType: String, Codable { case once, anniversary }
enum CalendarKind: String, Codable { case gregorian, lunar }
```

**注意**：无 `completedAt` 字段。**完成即硬删除**（参见 §1 哲学），数据库永远只有未完成的提醒。

**派生计算（不入库）**：

- `nextOccurrence: Date` —— 单事就是 `dueDate`；年度纪念日按 `Calendar(identifier: .chinese)` 或 `.gregorian` 算「下一次发生日期」
- `daysUntilNext: Int` —— 用于倒数显示
- `displaySection: Section` —— 今天 / 明天 / 本周 / 即将到来（无 .done）

---

## 4. 架构与模块

```
ios-swift/
├── Niannian.xcodeproj
├── Niannian/
│   ├── NiannianApp.swift             // App 入口 + .modelContainer
│   ├── ContentView.swift             // 根视图（持有 TabRouter，v1.0 单页其实没 tab）
│   ├── Features/
│   │   ├── Home/
│   │   │   ├── HomeView.swift        // 主页
│   │   │   ├── ReminderRow.swift     // 单事卡片
│   │   │   ├── AnniversaryRow.swift  // 生日卡片（粉色 + 倒数）
│   │   │   ├── EmptyStateView.swift  // 空状态（治愈插画）
│   │   │   └── HomeViewModel.swift   // @Observable
│   │   ├── Compose/
│   │   │   ├── ComposeSheet.swift    // 底部弹窗表单
│   │   │   ├── TimePicker.swift      // 时间药丸 + 农历切换
│   │   │   └── ComposeViewModel.swift
│   │   ├── Settings/
│   │   │   ├── SettingsView.swift
│   │   │   ├── SoundPickerView.swift
│   │   │   ├── ThemePickerView.swift
│   │   │   └── AboutView.swift
│   │   └── Paywall/
│   │       ├── PaywallView.swift     // 试用结束 / 解锁购买
│   │       └── TrialBanner.swift     // 主页顶部「试用剩 X 天」浮条
│   ├── Core/
│   │   ├── Storage/
│   │   │   ├── ModelContainer+Config.swift
│   │   │   └── ReminderRepository.swift  // 增删改查的 facade
│   │   ├── Notifications/
│   │   │   ├── NotificationScheduler.swift  // UNUserNotificationCenter
│   │   │   └── PermissionRequester.swift
│   │   ├── LunarCalendar/
│   │   │   ├── LunarConverter.swift  // 公历↔农历
│   │   │   └── NextOccurrenceCalculator.swift
│   │   ├── Haptics/
│   │   │   └── Haptic.swift          // soft / light / medium / success
│   │   ├── Sound/
│   │   │   ├── SoundPlayer.swift     // AVAudioPlayer 封装
│   │   │   └── SoundLibrary.swift    // 5 个内置音效
│   │   ├── Purchase/
│   │   │   ├── PurchaseService.swift // StoreKit 2
│   │   │   └── Entitlements.swift    // @Observable 单例
│   │   ├── Backup/
│   │   │   ├── BackupExporter.swift  // 序列化为 .niannian-backup.json
│   │   │   ├── BackupImporter.swift
│   │   │   ├── ICloudDriveSync.swift // Ubiquitous Container 自动写入
│   │   │   └── ShareSheetCoordinator.swift
│   │   └── Theme/
│   │       └── ThemePalette.swift    // 4 个主题色配置
│   └── Resources/
│       ├── Sounds/                   // 5 × .caf 文件
│       ├── Illustrations/            // 空状态 / onboarding SVG
│       ├── Assets.xcassets/          // App Icon · 主题色 · 各种 PNG
│       ├── zh-Hans.lproj/
│       │   └── Localizable.xcstrings
│       └── en.lproj/
│           └── Localizable.xcstrings
└── NiannianTests/
    ├── LunarConverterTests.swift     // 30+ case，覆盖闰月跨年
    ├── NextOccurrenceTests.swift
    └── ReminderRepositoryTests.swift
```

### 关键技术决策

| 项 | 选型 | 原因 |
|---|---|---|
| iOS 最低版本 | iOS 17.0 | 拿到 SwiftData / Observation / symbolEffect / String Catalog |
| 数据持久化 | SwiftData | 原生，无 Core Data 样板代码 |
| 通知 | UserNotifications 框架本地通知 | 不需要服务端，零成本 |
| 农历转换 | `Calendar(identifier: .chinese)` 原生 | 不引第三方库，Apple 维护准确性 |
| 付费 | StoreKit 2 | iOS 15+ 原生，无 RevenueCat 中间层 |
| 状态管理 | `@Observable` macro + 单例 ViewModel | iOS 17 推荐，比 `@StateObject` 性能好 |
| 动效 | SwiftUI `.animation` + `withAnimation` + `.symbolEffect` | 全原生 |
| 音效 | `AVAudioPlayer` + `.caf` 文件 | 比 AVPlayer 轻 |
| 触感 | `UIImpactFeedbackGenerator` / `UINotificationFeedbackGenerator` | 系统原生 |
| 国际化 | String Catalog（`.xcstrings`） | iOS 17 推荐 |
| 备份 | iCloud Drive Ubiquitous Container + Share Sheet | 全免费、零开发量 |

---

## 5. 视觉系统

### 色板（Daylio 风莫兰迪 + 治愈系）

```
基础（不可改）：
  scaffold       #FAF7F4   奶白
  canvas         #F2EDE8   柔灰底
  card           #FFFFFF   纯白卡
  text-primary   #3D3A35   柔黑
  text-secondary #6F6962
  text-disabled  #B0A89F
  divider        #ECE6DF

成功色：
  success        #B5C99A   治愈绿（完成态勾选）

生日 accent：
  birthday-bg    #F8DDE0   粉渐变背景
  birthday-ink   #B26B7E   粉色字 / icon

主题色（用户可选，4 选 1，付费解锁后 4 选 1）：
  primary-pink   #E8B4B8   莫兰迪粉（默认 · 永久免费）
  primary-purple #C9B4E8   浅紫（付费）
  primary-blue   #B4D8E8   雾蓝（付费）
  primary-amber  #E8D6B4   暖黄（付费）

主题色深款（仅 hover / press / cta 渐变下端用）：
  primary-deep   #D4889A   等
```

### 排版

| 用途 | 字体 | 大小 / 字重 |
|---|---|---|
| 主标题 / 品牌字 | SF Pro Display + PingFang SC | 32px / Bold |
| 副标题 / 段头 | SF Pro Display + PingFang SC | 17px / Semibold |
| 卡片标题 | SF Pro Text + PingFang SC | 16px / Medium |
| 元信息 / 时间 | SF Pro Text + PingFang SC | 12-13px / Semibold |
| 倒数大数字 | SF Pro Display | 28px / Bold |

### 圆角与卡片

- 卡片：`20pt`
- 药丸按钮：`999pt`
- iPhone 模拟边框：`56pt`（mockup 用）
- 阴影：`0 6 24 rgba(80,60,50,0.06)` 极轻，避免重阴影

---

## 6. 动效 · 音效 · 触感系统

### 动效原则

- **所有过渡用 `.spring`**，不用 `.easeInOut`
- **默认参数**：`response: 0.4, dampingFraction: 0.7`
- **完成动效是核心瞬间**，最值得堆资源

### 完整动效表

| 场景 | 动效 | 音效 | 触感 |
|---|---|---|---|
| 进入主页 | 列表卡片自上而下错落弹入（每张延迟 0.05s） | — | — |
| 点击 + FAB | FAB 缩放 0.9 → 弹回，sheet 自下滑入 | tick | soft |
| 输入标题 | 输入框边框柔光 + 字符浮现 | — | — |
| 切换提醒类型 | 滑块平滑 + 表单字段渐变 | pop | light |
| **完成任务（核心瞬间，立即硬删除）** | ① 勾选圈缩放 + 治愈绿填充 ② 卡片下沉 + alpha→0 + 高度收拢 ③ 上下卡片合拢 ④ 旁边飞出 2-3 片花瓣 ⑤ 底部浮现「已放下一件心事 🌸」持续 1.5s | **叮咚** | medium |
| 删除任务（长按或左滑，立即硬删除）| 卡片左滑出屏 + 上下卡片合拢 + Toast「已删除」| swoosh | rigid |
| 生日卡进入「还有 7 天」 | 卡片轻微脉冲（一次） | — | — |
| 生日当天 | 卡片切金粉光晕动画 + 9:00 推送 | celebrate | success |
| 拉到顶下拉 | 弹簧回弹 + 顶部出现小心形 | — | — |
| 空状态 | 郁金香插画轻摆 + 心形浮起循环 | — | — |

### 音效（5 个内置 + 静默）

| 名称 | 触发 | 时长 | 来源 |
|---|---|---|---|
| 叮咚（默认） | 完成 / 推送 | ~0.6s | Mixkit / Freesound CC0 → 用户后续替换 |
| 风铃 | 推送 | ~0.8s | 同上 |
| 水滴 | 完成 | ~0.4s | 同上 |
| 钢琴音 | 推送 | ~0.5s | 同上 |
| 庆祝铃声 | 生日当天 | ~1.0s | 同上 |
| 静默 | — | — | 空 .caf |

**资产策略**：实施阶段先用占位（5 × 1KB 静默 `.caf` + 文件名标注 TODO），同时筛 5 组 Mixkit / Freesound 候选放进 `Resources/Sounds/_candidates/`。用户试听后选 3 个进 ship 版。

### 触感分级

```swift
enum HapticKind {
    case soft     // .impactOccurred(intensity: 0.5)
    case light    // .light
    case medium   // .medium
    case rigid    // .rigid
    case success  // UINotificationFeedbackGenerator success
}
```

### 避免油腻清单

- ❌ 粒子爆炸 / 全屏礼花 / 大字号庆贺
- ❌ "连续完成 X 个"成就弹窗
- ❌ 积分 / 等级 / 徽章
- ❌ 强制评分弹窗（用 SKStoreReviewController 自然触发，最多 1 次/年）

---

## 7. 国际化（i18n）

### 支持语言

- 中文（zh-Hans）—— 默认
- 英文（en）—— v1.0 同步上

### 实施方式

- 所有 UI 字符串走 `String Catalog`（`.xcstrings`），iOS 17 原生工具链
- **品牌名**「念念」保持中文，英文环境下显示 `Niannian`
- 农历功能：英文 locale 下默认隐藏，Settings 提供开关「Show lunar calendar (中国农历)」让海外华人能开
- 价格：StoreKit 2 自动本地化（¥18 ↔ $2.99）
- 文案风格：
  - 中文走情绪词「心事」「念着」「放下啦」
  - 英文走平实词 "Sweet things"、"Done"、"Remember"，不直译情绪词

### 关键字符串清单（占位文案，可后续调整）

```
brand_name              念念 / Niannian
brand_tagline           你心里的事，我替你记着 / Sweet things to remember
home_empty_line1        今天没有要念的事 / Nothing to remember today
home_empty_line2        心情可以歇一下 / Take a break, your heart deserves it
home_section_today      今天 / Today
home_section_tomorrow   明天 / Tomorrow
home_section_thisweek   本周 / This week
home_section_upcoming   即将到来 / Upcoming
compose_title           记一件心事 / Add a reminder
compose_placeholder     想念着什么？ / What do you want to remember?
compose_type_once       一次提醒 / One-time
compose_type_anniv      年度纪念日 / Anniversary
compose_cta             念着 ❤︎ / Save ❤︎
done_toast              已放下一件心事 🌸 / Set free 🌸
delete_toast            已删除 / Deleted
settings_sound          提示音 / Sound
settings_haptic         触感反馈 / Haptics
settings_theme          主题色 / Theme
settings_lunar          显示农历 / Show lunar calendar
settings_unlock_title   解锁全部主题与音效 / Unlock all themes & sounds
settings_unlock_price   ¥18 一次买断 / $2.99 one-time
paywall_trial_remain    试用还剩 %d 天 / %d days of trial left
paywall_trial_end       试用结束啦，留下来吗 / Trial ended, stay with us?
```

---

## 8. 付费与上架

### 收费模型

```
免费基础功能（永久）：
  - 单事提醒
  - 年度纪念日
  - 默认粉色主题
  - 默认「叮咚」音效
  - iCloud Drive 备份 + Share Sheet 导出

7 天免费试用全部高级功能：
  - 4 个主题色全部可选
  - 5 种音效全部可用
  - 无「免费版」水印

试用结束 → Paywall：
  - 单 SKU：niannian.lifetime
  - ¥18 一次买断（中国大陆）/ $2.99（美国）/ 其他地区 Apple 自动本地化对应档位
  - Apple 30% 抽成后 ¥12.6/单到手
```

### StoreKit 2 实现

| 文件 | 职责 |
|---|---|
| `PurchaseService.swift` | 加载 Products，发起购买，监听 `Transaction.currentEntitlements` |
| `Entitlements.swift` | `@Observable` 单例，暴露 `isLifetimeUnlocked: Bool` |
| `PaywallView.swift` | 全屏 paywall，主图 + 卖点 + 价格 + 恢复购买 |
| `TrialState.swift` | 计算 7 天试用剩余天数 — 首启时间存 Keychain（卸装重装不重置，避免薅羊毛）|

### Paywall 卖点文案（v1.0 占位）

1. 🎨 4 种治愈主题色（莫兰迪粉 / 浅紫 / 雾蓝 / 暖黄）
2. 🎵 5 种轻柔提示音
3. 💾 永久使用、一次买断、未来更新免费
4. ☁️ 无需账号、无需登录、本地存储

### App Store 上架清单

| 项 | 内容 |
|---|---|
| Bundle ID | `com.dwy.niannian` |
| App 名 | 念念（zh）/ Niannian（en）|
| 副标题 | 心里念着的事，到时候提醒你 / Sweet things to remember |
| 关键词 zh | 提醒,清单,生日,纪念日,农历,记事,治愈,女生,简约 |
| 关键词 en | reminder, anniversary, birthday, lunar, todo, cute |
| 类别 | 效率（Productivity） |
| 年龄分级 | 4+ |
| 截图 | 5 张 6.7" + 5 张 6.5"，覆盖 主页/生日/新建/完成动效/设置 |
| 隐私政策 | 必填，需做单页（不收集任何数据） |
| 数据收集声明 | App Privacy 全选「Data Not Collected」 |
| 测试账号 | 无登录账号，但需在审核备注中说明 StoreKit 沙盒测试流程 |

---

## 9. 数据备份方案

### 自动备份（iCloud Drive）

- 每日凌晨 2:00 静默把全量 Reminder 序列化为 JSON
- 写到 `iCloud.com.dwy.niannian` Ubiquitous Container
- 文件名：`niannian-backup-YYYY-MM-DD.json`
- 保留最近 7 天，旧的自动删除
- 用户在 iOS「文件」App → iCloud → 念念 里可见
- 5GB Apple 免费空间足够（10000 条 Reminder ≈ 2MB）

### 手动导出（Share Sheet）

- Settings → 导出数据 → 弹出 iOS 原生 `UIActivityViewController`
- 用户自选目的地：iCloud Drive / 微信收藏 / AirDrop / 邮件 / 阿里云盘 / 坚果云 / 任意接入「文件」的云盘
- 同一份 JSON 格式

### 恢复（导入）

- Settings → 从备份恢复 → 弹出文件选择器
- 验证格式 → 提示「将合并 N 条记录」→ 用户确认 → 写入
- 冲突策略：同 `id` 保留最新 `createdAt`

### 国内可用性

- iCloud 大陆由云上贵州托管，所有 iOS 用户默认可用
- 手动导出走 Share Sheet，国内常用的微信/阿里云盘/坚果云都已对接 iOS Files

---

## 10. 占位资产清单

下面是 MVP 开发期间需要的资产，**先用占位不阻塞开发，后续替换实际资源**：

### 待提供（用户后续给）

| 资产 | 占位策略 | 位置 |
|---|---|---|
| 5 个音效 `.caf` | 用 1KB 静默 caf + 文件名 TODO 标记 | `Resources/Sounds/{ding,bell,drop,piano,celebrate}.caf` |
| App Icon 1024×1024 | 用纯色 #E8B4B8 + 白色「念」字（App Icon 不可 localize，中英文统一）| `Assets.xcassets/AppIcon.appiconset/` |
| 空状态插画（郁金香）| 用 SF Symbol `tulip.fill` + 粉色 tint 凑合 | `Resources/Illustrations/empty-state.svg` |
| Paywall 主图 | 用 4 色色板示意图 | `Resources/Illustrations/paywall-hero.png` |
| 5 张 App Store 截图 | 用 mockup HTML 截图替代 | 提交前替换为真机截图 |
| 5 张 App Store 截图（英文）| 同上，i18n 后渲英文 UI 截图 | 同上 |

### 实施阶段我会代办

| 任务 | 说明 |
|---|---|
| 筛选 5 组 Mixkit/Freesound CC0 候选音效 | 放 `_candidates/` 目录，用户试听后选 |
| 用 AI 生成 1 张占位郁金香插画 | 风格描述：水彩、莫兰迪粉、治愈系 |
| 起草隐私政策落地页 | 单 HTML 文件，部署到 GitHub Pages |
| ASO 关键词初版 | 用 App Store Connect Sensor Tower 数据辅助 |

---

## 11. 风险与缓解

| 风险 | 概率 | 影响 | 缓解 |
|---|---|---|---|
| ① 农历转换边界 case（闰月、转换跨年） | 中 | 显示错日子 = 灾难 | 写 30+ 单元测试覆盖 1900-2100 边界 |
| ② Apple 审核拒「App 太薄」（Guideline 4.2）| 低-中 | 拒 1-2 次 | 提交时用 ASO 强调「为女性优雅设计」+ 截图突出动效音效；不强调「提醒」功能（避免与系统 Reminders 比） |
| ③ 通知权限拒绝率高 → 提醒功能废 | 高 | 核心价值断 | 首次启动 onboarding 用治愈插画 + 文案引导；关键场景（创建第一条提醒后）再请求 |
| ④ Daylio 风插画资产难做 | 中 | 视觉降级 | v1.0 只用 1 张空状态插画 + emoji 表情，**不阻塞开发**。插画师外包或 AI 生成单图 |
| ⑤ 价格 ¥18 转化率低 | 中 | 收入不及预期 | 7 天试用 + StoreKit 2 内置 A/B 试验位准备，v1.1 起根据数据调整 |
| ⑥ 农历开关在英文 locale 默认关，海外华人用户找不到 | 低 | 反馈差评 | Settings 开关位置明显，FAQ 写明「中国农历支持」 |

---

## 12. 3 周时间线

| 周次 | 工作日 | 任务 | 产出 |
|---|---|---|---|
| **W1** | Day 1-2 | Xcode 项目脚手架、Bundle ID、Asset Catalog、4 主题色、SwiftData 模型、模块骨架 | 跑得起来的空 App |
| | Day 3-5 | 主页 UI（混排列表、空状态、FAB）· 新建底部 sheet · 数据增删改 | 能记事的本地版 |
| **W2** | Day 6-8 | 本地通知调度 · 农历转换 · 年度纪念日「下次发生日」计算 · 提前提醒 | 提醒打通 |
| | Day 9-10 | 动效全套（弹簧 / 花瓣飞起 / 完成态过渡）· 5 个候选音效筛选 · 触感反馈 | 情绪价值核心完成 |
| **W3** | Day 11-12 | 设置页 · 主题色切换 · iCloud Drive 备份 · Share Sheet 导出 | 全功能 |
| | Day 13-14 | StoreKit 2 接入 · Paywall · 7 天试用逻辑 · i18n（中/英）| 可上架版 |
| | Day 15 | TestFlight 提交 · 截图制作 · ASO 文案 · 隐私政策落地页 | 提审 |
| **W3+** | Day 16-18 | Apple Review（1-3 天）· 修审核反馈 | 上架 |

**人力**：独立开发 + Claude 辅助 = 实际工作 40-60 小时，3 周自然时间含审核。

---

## 13. v1.1 / v1.2 路线（不在 MVP 范围）

| 版本 | 时间 | 内容 |
|---|---|---|
| v1.1 | v1.0 上架 4-6 周后 | iCloud Sync（CloudKit 系统级）· Widget · 更多语言（日 / 韩 / 繁中）· 自定义重复（每周 / 每月）|
| v1.2 | v1.1 上架 4-8 周后 | 云订阅 ¥3.9/月（仅当 v1.0 PMF 验证后做）· AI（用户 BYO API Key）|
| v1.3 | v1.2 上架 4-8 周后 | Apple Watch 表盘 · Lock Screen Live Activity · 主题包内购 |

---

## 14. 命名约定

| 类型 | 风格 | 示例 |
|---|---|---|
| Swift 文件 | `UpperCamelCase` | `HomeView.swift` |
| Swift 类型 | `UpperCamelCase` | `class HomeViewModel` |
| Swift 变量 / 函数 | `lowerCamelCase` | `let dueDate`, `func saveReminder()` |
| 资源文件 | `kebab-case` | `empty-state.svg`, `tulip-spring.caf` |
| Asset Catalog | `UpperCamelCase` | `AppIcon`, `ThemePink` |
| String Catalog Key | `snake_case` | `home_empty_line1` |

---

## 15. 验收标准

MVP v1.0 上架前必须通过：

- [ ] 所有 UI 文案走 String Catalog（中 + 英全覆盖，无硬编码）
- [ ] 农历测试覆盖 1900-2100，含 24 次闰月
- [ ] 通知权限被拒后 App 不崩溃，主页显示「打开通知才能提醒哦」引导
- [ ] iCloud Drive 备份在「文件」App 里能看到
- [ ] Share Sheet 导出能成功发到微信收藏
- [ ] StoreKit 2 沙盒测试买断成功 + 恢复购买成功
- [ ] 7 天试用倒计时正确（基于 Keychain 持久化的首启时间，卸装重装不刷新）
- [ ] 所有动效 60fps 流畅（iPhone 12 及以上）
- [ ] App Privacy 声明全选 "Data Not Collected"
- [ ] 隐私政策落地页可访问，链接配置正确
- [ ] App Store 截图 5 张（中 + 英各 5）
