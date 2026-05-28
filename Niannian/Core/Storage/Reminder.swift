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
    var createdAt: Date

    var type: ReminderType {
        get { ReminderType(rawValue: typeRaw) ?? .once }
        set { typeRaw = newValue.rawValue }
    }

    var calendarKind: CalendarKind {
        get { CalendarKind(rawValue: calendarRaw) ?? .gregorian }
        set { calendarRaw = newValue.rawValue }
    }

    init(
        title: String,
        type: ReminderType,
        dueDate: Date,
        calendarKind: CalendarKind = .gregorian,
        notifyAdvanceDays: Int = 0
    ) {
        self.id = UUID()
        self.title = title
        self.typeRaw = type.rawValue
        self.dueDate = dueDate
        self.calendarRaw = calendarKind.rawValue
        self.notifyAdvanceDays = notifyAdvanceDays
        self.createdAt = Date()
    }
}
