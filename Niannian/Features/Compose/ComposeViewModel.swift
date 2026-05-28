import Foundation
import Observation

enum ComposeError: Error {
    case emptyTitle
}

@MainActor
@Observable
final class ComposeViewModel {
    private let repo: ReminderRepository
    private let scheduler: NotificationScheduler?

    var title: String = ""
    var type: ReminderType = .once
    var dueDate: Date = Date().addingTimeInterval(3600)
    var calendarKind: CalendarKind = .gregorian
    var notifyAdvanceDays: Int = 0

    static let maxTitleLength = 30

    init(repo: ReminderRepository, scheduler: NotificationScheduler? = nil) {
        self.repo = repo
        self.scheduler = scheduler
    }

    func save() throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ComposeError.emptyTitle }
        let final = String(trimmed.prefix(Self.maxTitleLength))
        let r = try repo.create(
            title: final,
            type: type,
            dueDate: dueDate,
            calendarKind: type == .anniversary ? calendarKind : .gregorian,
            notifyAdvanceDays: type == .anniversary ? notifyAdvanceDays : 0
        )
        if let scheduler = scheduler {
            Task { await scheduler.schedule(r) }
        }
    }
}
