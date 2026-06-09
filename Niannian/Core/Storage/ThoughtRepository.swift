import Foundation
import SwiftData

/// 闪电胶囊条目的 CRUD facade，统一收口对 ModelContext 的访问（与 ReminderRepository 对齐）。
@MainActor
final class ThoughtRepository {
    let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// 创建并持久化一条想法。
    @discardableResult
    func create(text: String) throws -> Thought {
        let t = Thought(text: text)
        context.insert(t)
        try context.save()
        return t
    }

    /// 更新文本，同步刷新 updatedAt。
    func update(_ t: Thought, text: String) throws {
        t.text = text
        t.updatedAt = Date()
        try context.save()
    }

    func delete(_ t: Thought) throws {
        context.delete(t)
        try context.save()
    }

    /// 按记录时间倒序（最近的在前）。
    func all() throws -> [Thought] {
        let descriptor = FetchDescriptor<Thought>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }
}
