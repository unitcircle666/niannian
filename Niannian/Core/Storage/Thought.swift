import Foundation
import SwiftData

/// 闪电胶囊条目：记录某一刻脑中的想法。与 Reminder 语义不同——
/// 想法是长期留存的速记，不走「完成即销毁」，由用户显式删除。
@Model
final class Thought {
    @Attribute(.unique) var id: UUID
    var text: String
    var createdAt: Date
    var updatedAt: Date

    init(text: String, createdAt: Date = Date()) {
        self.id = UUID()
        self.text = text
        self.createdAt = createdAt
        self.updatedAt = createdAt
    }
}
