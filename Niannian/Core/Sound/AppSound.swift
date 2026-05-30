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
