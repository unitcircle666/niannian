# 念念 · 农历显示 & 一次性时间 / 过期态 设计

- 日期：2026-05-31
- 状态：已通过设计评审，待用户复核 spec
- 范围：纪念日农历显示与本地化、日历开关简化、一次性任务默认时间与时间校验、过期一次性任务状态

## 背景 / 现状问题

1. **农历纪念日不显示农历日期**：`AnniversaryRow.dateLabel`（`Niannian/Features/Home/AnniversaryRow.swift:89`）用公历 `MMMMd` 格式化「下次发生」的公历日，只挂一个「农历」胶囊标签——农历生日实际显示成「农历 7月8日」（误导），而非「六月初四」。
2. **`showLunar` 职责重叠且仅中文**：`AppSettings.showLunarKey`（`settings.showLunar`）既是设置页 toggle（`SettingsView.swift:43`），又门控 compose 的公历/农历选择器（`ComposeSheet.swift:33`，判断 `AppLanguage.isChinese && showLunar`）。
3. **一次性默认时间无缓冲、过去时间静默夹紧**：工作区当前 `ComposeViewModel` 默认 `dueDate = now`，保存时 `max(dueDate, onceLowerBound)` 静默上抬，无反馈。
4. **过期一次性任务混入「今天」**：`NextOccurrenceCalculator.next(.once)` 直接返回 `dueDate`（即使已过），`HomeViewModel.group` 里 `days <= 0` 全归 `.today`，过期项无区分。

## 目标

- 农历纪念日显示真正的农历日期，并按语言本地化。
- 农历项同时显示公历落点（双历）；公历项只显公历。
- 删除设置页「显示农历」开关，农历逻辑收敛到 compose 单一控件。
- 一次性默认时间 = 当前 +1 小时；不允许早于现在，过点保存软提示。
- 过期一次性任务独立「已过期」分组置顶。

## 非目标（明确不做，违背「完成即销毁」）

- 过期任务自动清理 / 自动删除。
- 过期重发提醒。
- 「逾期 N 天」「完成 N 件」等任何统计。
- 引第三方农历库（CLAUDE.md 禁）。

## 设计

### 1. 农历范围与本地化

**适用 locale**：`zhHans` / `zhHant` / `ko`。`en` / `ja` / `de` / `fr` / `es` 只提供公历，不出农历开关、不显示农历串。

**计算口径**：始终用 Foundation `Calendar(identifier: .chinese)`（中国农历）。Foundation 不提供韩国 / 日本 / 越南各自的农历算法，韩语用户在极少数边界日会与本国 음력 差一天——这是 Foundation 限制且禁第三方库，接受并不修正。

**新增 `LunarFormatter`**（`Niannian/Core/LunarCalendar/LunarFormatter.swift`）：
- 职责：`LunarDate`（或公历 Date）→ 当前 locale 的农历显示串。
- 期望输出：
  - zh：`六月初四` / 闰月 `闰六月初四`
  - ko：`음력 6월 4일`
- 实现：`DateFormatter` 设 `calendar = Calendar(identifier: .chinese)` + 对应 `locale`，闰月前缀单独处理（`isLeapMonth`）。
- 风险：各 locale 下 `DateFormatter` 对中国历的真实输出（尤其 ko、闰月）需在实现期用单测钉死预期串；若系统输出不理想，退化为手工拼接（月/日数字 + 本地化「农历/음력」前缀）。

**`AnniversaryRow.dateLabel` 改造**：
- 农历项（且 locale ∈ {zh,ko}）：`〔LunarFormatter(下次发生)〕· 〔公历 MMMd(下次发生)〕`，农历主、公历落点次。沿用现有「农历」胶囊。
- 公历项：只显公历（保持现状）。
- 边界：农历数据在非 zh/ko 语言下查看（历史数据 / 备份导入）→ 无农历串，回退只显公历落点（如 `7月8日`），不崩。

### 2. 开关简化

- **删除** `showLunar` 全链路：`AppSettings.showLunarKey`、`SettingsView` 的 toggle 行与 `settings.showLunar` `@AppStorage`、i18n key `settings_show_lunar` 与（若仅此一项）`settings_section_lunar`。
- compose 公历/农历门控：`AppLanguage.isChinese && showLunar` → 改为 `locale ∈ {zhHans, zhHant, ko}`。
- **控件形态**：保留现有「公历 / 农历」二选一段控件，默认**公历**。理由：公历/农历是日历**类型**选择，段控件比 on/off Toggle 语义更贴。（备选：单个 Toggle『农历』off=公历；实现成本低，若后续要换一句话的事。）
- 持久层：`Reminder.calendarKind` 已持久化，备份导出/导入不受影响，无需迁移。

### 3. 一次性任务默认时间与校验

- 默认 `dueDate = now() + 3600`（当前 +1 小时）。
- `onceLowerBound = min(now(), editing?.dueDate ?? now())` 保留（编辑已过期项时不强行抬高）。
- DatePicker：once 用 `in: onceLowerBound...`（已实现），纪念日不限（可选过去）。
- **保存兜底校验**：once 保存时若 `dueDate < now()`（面板长开导致时间流逝）→ **不创建**，日期行下方内联红字「时间已过，请重选」（复用 `titleHasError` 的内联错误模式，**不弹 toast**）。移除现有静默 `max(dueDate, onceLowerBound)` 夹紧。
- 新增 i18n key：`compose_time_past`。

### 4. 过期态

- 新增 `HomeSection.expired`，排序**置顶**（在 `.today` 之前）。
- `HomeViewModel.group` 调整：
  - once 且 `occurrence < now` → `.expired`（过点即进，含当天已过点）。
  - `.today` 改判为「今天且未过点」（occurrence 在今天且 `>= now`）。
  - 纪念日 `occurrence` 恒在未来，永不进 `.expired`。
- 样式：`.expired` 分组标题用 danger 色；行内时间（`.when`）danger 色；行为不变（可完成 / 删除 / 编辑、右滑删除）。
- 通知：过期任务不自动删除、不重发；其通知此前已触发，不重排。
- i18n：新增 `home_section_expired`。

## 数据 / 持久层影响

- **无 SwiftData schema 变更**：`Reminder` 不新增字段（不加 `completedAt` / `isCompleted` / 过期标记，符合核心哲学；过期是由 `dueDate` 与「现在」实时推导的派生状态，不落库）。

## i18n 变更

- 新增：`compose_time_past`、`home_section_expired`（8 语补齐；农历串本地化仅 zh/ko 有真实意义）。
- 删除：`settings_show_lunar`、`settings_section_lunar`（若该分组仅此一项）。

## 测试计划

- `LunarConverterTests` / 新增 `LunarFormatterTests`：各 locale（zh-Hans / zh-Hant / ko）农历串输出 + 闰月（如闰六月）预期值；1900–2100 关键边界沿用现有覆盖。
- `NextOccurrenceCalculatorTests`：维持现有农历/闰月用例，确认改动不回归。
- `HomeViewModelTests`：新增 `.expired` 分组用例——注入固定 `now`，once `dueDate` 在 now 前（expired）、今天且 now 后（today）、明天（tomorrow）。
- `ComposeViewModelTests`：默认 `dueDate == now + 3600`；保存时 `dueDate < now` 被拦截、不落库、暴露错误标志。
- `DaysUntilTests`：若为过点判定引入 `isPast`/时间级比较，补用例。

## 风险 / 待实现期确认

- `DateFormatter` + `.chinese` 在 ko / 闰月下的真实输出（实现期单测钉死，必要时退手工拼接）。
- 韩语农历与本国 음력 偶发差一天（Foundation 限制，已接受）。
