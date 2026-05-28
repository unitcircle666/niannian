import Foundation
import SwiftData

@MainActor
final class ReminderRepository {
    let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    @discardableResult
    func create(
        title: String,
        type: ReminderType,
        dueDate: Date,
        calendarKind: CalendarKind,
        notifyAdvanceDays: Int
    ) throws -> Reminder {
        let r = Reminder(
            title: title,
            type: type,
            dueDate: dueDate,
            calendarKind: calendarKind,
            notifyAdvanceDays: notifyAdvanceDays
        )
        context.insert(r)
        try context.save()
        return r
    }

    func update(_ r: Reminder, mutate: (Reminder) -> Void) throws {
        mutate(r)
        try context.save()
    }

    /// Hard delete. Completion / swipe / long-press 都走这条路径. 无回收站.
    func delete(_ r: Reminder) throws {
        context.delete(r)
        try context.save()
    }

    func all() throws -> [Reminder] {
        let descriptor = FetchDescriptor<Reminder>(
            sortBy: [SortDescriptor(\.dueDate, order: .forward)]
        )
        return try context.fetch(descriptor)
    }
}
