import SwiftUI

/// 首页分组枚举。顺序决定 List 中各 Section 的渲染顺序。
/// .expired 置首：过点一次性任务优先呈现，提醒用户处理。
/// 无 .done — 完成即销毁，不存在"已完成"区。
enum HomeSection: String, CaseIterable, Identifiable {
    case expired, today, tomorrow, thisWeek, upcoming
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
