import SwiftUI

enum HomeSection: String, CaseIterable, Identifiable {
    case today, tomorrow, thisWeek, upcoming
    // 注意：无 .done — 完成即销毁，不存在"已完成"区

    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .today:    "home_section_today"
        case .tomorrow: "home_section_tomorrow"
        case .thisWeek: "home_section_thisweek"
        case .upcoming: "home_section_upcoming"
        }
    }
}
