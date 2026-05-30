import SwiftUI

enum HomeSection: String, CaseIterable, Identifiable {
    case today, tomorrow, thisWeek, upcoming
    // 注意：无 .done — 完成即销毁，不存在"已完成"区

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .today:    loc("home_section_today")
        case .tomorrow: loc("home_section_tomorrow")
        case .thisWeek: loc("home_section_thisweek")
        case .upcoming: loc("home_section_upcoming")
        }
    }
}
