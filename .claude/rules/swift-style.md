---
paths:
  - "**/*.swift"
---

# Swift 代码规范（念念）

编辑任何 `.swift` 时遵守。仅覆盖代码写法层；业务约束（完成即销毁、视觉调性、农历、StoreKit、i18n）见 `CLAUDE.md`，不在此重复。

## 1. 缩进与格式

- **4 空格缩进**，不用 Tab。
- 类型 / 函数声明参数过长时换行，每参数一行，右括号 `) -> X` 单起一行（参照 `ReminderRepository.create`）。
- 一行只做一件事，避免把多个 `if` 挤进一行 —— 例外：`HomeViewModel.group` 那种紧凑分支判断保持原样，不要拆散。

## 2. 命名

- 类型 `UpperCamelCase`，属性 / 方法 / 局部变量 `lowerCamelCase`。
- **局部短生命周期变量可用短名**（`r` = reminder、`f` = formatter、`cal` = calendar），项目已大量使用，保持一致。
- 存储 / 持久层禁出现 `completedAt` / `isCompleted` / `archived` 等字段（见 CLAUDE.md 哲学）。

## 3. 类型声明

状态对象统一 iOS 17 写法，不要 `ObservableObject / @Published / @StateObject`：

```swift
@MainActor                  // 所有触碰 ModelContext / UI 的类型都标
@Observable                 // 替代 ObservableObject
final class HomeViewModel { // 非继承类一律 final
    private let repo: ReminderRepository  // 依赖私有 + 构造注入
}
```

## 4. 注释（中文）

- 公开类型 / 方法用 `///` 文档注释，说明**意图**而非复述代码。
- 关键约束 / 反直觉处用行内 `//` 标注触发条件，例如：

```swift
/// 完成即硬删除。无回收站。
func complete(_ r: Reminder) throws {
    try repo.delete(r)
}
```

- 注释里**禁止 emoji**；引用其他规则写「见 CLAUDE.md X 节」。

## 5. 控制流：信任上游，不过度防御

只在系统外边界（用户输入、文件 / 网络读入、外部 API）校验；内部调用信任类型签名。

```swift
// 好：early return，无多余 else
guard !isCompleting else { return }
withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { isCompleting = true }
```

- 不写 `value ?? default` 兜已有明确来源的值。
- 不写 `try? { ... }` 吞异常掩盖 bug；只 catch 预期的具体错误，其余让它抛。
- 持久 / 备份层方法用 `throws` 透传错误，由调用方决定处理，不在底层吞。

## 6. 图标：矢量图，禁止 emoji

UI 图标**一律 SF Symbols 矢量图**（`Image(systemName:)`），任何视图、文案、注释都**禁止 emoji**：

```swift
// 好：SF Symbols 矢量图标，跟随主题色
Image(systemName: "checkmark")
    .font(.system(size: 11, weight: .bold))
    .foregroundStyle(.white)

// 禁止：emoji 当图标
Text("✅")   // ❌ 不允许
```

浪漫 / 少女装饰（花瓣、心形等）仅 `ThemePalette.isDecorative` 主题启用，判断走 `isDecorative`，不写死主题名。

## 7. 颜色 / 字体 / 动效 token 化

- 颜色走 `ColorTokens.*` 或 `theme.*`，**禁止硬编码 `ThemePalette.pink`**；accent 跟随当前主题。
- 字体用 `.font(.system(size:weight:))`。
- 动效统一 `.spring(response:dampingFraction:)`，不用 `.easeInOut`。

## 8. 文案与时间

- 所有 UI 文案走 `String(localized: "snake_case_key")`，**禁止硬编码字面量**。
- 业务逻辑里「现在」作为依赖注入（`now: @escaping () -> Date = { Date() }`），方便单测固定时间，禁止直接散用 `Date()`。
- 农历只用 `Calendar(identifier: .chinese)` 原生 API，不引第三方库。
