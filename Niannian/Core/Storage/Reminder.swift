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
    /// 纪念日分类原始值；SwiftData 轻量迁移默认值 "other"，非 anniversary 时无业务意义。
    var categoryRaw: String = "other"
    var createdAt: Date

    var type: ReminderType {
        get { ReminderType(rawValue: typeRaw) ?? .once }
        set { typeRaw = newValue.rawValue }
    }

    var calendarKind: CalendarKind {
        get { CalendarKind(rawValue: calendarRaw) ?? .gregorian }
        set { calendarRaw = newValue.rawValue }
    }

    /// 纪念日类型。非 anniversary 时该值无业务意义，保持 other。
    var category: AnniversaryCategory {
        get { AnniversaryCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    init(
        title: String,
        type: ReminderType,
        dueDate: Date,
        calendarKind: CalendarKind = .gregorian,
        notifyAdvanceDays: Int = 0,
        category: AnniversaryCategory = .other
    ) {
        self.id = UUID()
        self.title = title
        self.typeRaw = type.rawValue
        self.dueDate = dueDate
        self.calendarRaw = calendarKind.rawValue
        self.notifyAdvanceDays = notifyAdvanceDays
        self.categoryRaw = category.rawValue
        self.createdAt = Date()
    }
}
