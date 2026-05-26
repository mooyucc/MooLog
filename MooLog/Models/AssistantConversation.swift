//
//  AssistantConversation.swift
//  MooLog
//

import Foundation
import SwiftData

@Model
final class AssistantConversation {
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \AssistantChatRecord.conversation)
    var messages: [AssistantChatRecord]

    var project: Project?

    init(createdAt: Date = .now, updatedAt: Date = .now) {
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.messages = []
    }
}

@Model
final class AssistantChatRecord {
    var id: UUID
    var roleRaw: String
    var content: String
    var createdAt: Date

    var conversation: AssistantConversation?

    init(
        id: UUID = UUID(),
        role: AssistantChatRole,
        content: String,
        createdAt: Date = .now
    ) {
        self.id = id
        self.roleRaw = role.rawValue
        self.content = content
        self.createdAt = createdAt
    }

    var role: AssistantChatRole {
        get { AssistantChatRole(rawValue: roleRaw) ?? .assistant }
        set { roleRaw = newValue.rawValue }
    }

    var uiMessage: AssistantChatMessage {
        AssistantChatMessage(id: id, role: role, content: content, createdAt: createdAt)
    }
}

enum AssistantConversationService {
    static func ensure(for project: Project, context: ModelContext) -> AssistantConversation {
        if let existing = project.assistantConversation {
            return existing
        }

        let conversation = AssistantConversation()
        conversation.project = project
        project.assistantConversation = conversation
        context.insert(conversation)
        try? context.save()
        return conversation
    }

    static func sortedMessages(in conversation: AssistantConversation) -> [AssistantChatRecord] {
        conversation.messages.sorted { $0.createdAt < $1.createdAt }
    }

    @discardableResult
    static func appendMessage(
        to conversation: AssistantConversation,
        role: AssistantChatRole,
        content: String,
        context: ModelContext
    ) -> AssistantChatRecord {
        let record = AssistantChatRecord(role: role, content: content)
        record.conversation = conversation
        conversation.messages.append(record)
        conversation.updatedAt = .now
        context.insert(record)
        try? context.save()
        return record
    }

    static func clear(conversation: AssistantConversation, context: ModelContext) {
        for record in conversation.messages {
            context.delete(record)
        }
        conversation.messages.removeAll()
        conversation.updatedAt = .now
        try? context.save()
    }

    static func updateMessageContent(
        recordID: UUID,
        in conversation: AssistantConversation,
        content: String,
        context: ModelContext
    ) {
        guard let record = conversation.messages.first(where: { $0.id == recordID }) else { return }
        record.content = content
        conversation.updatedAt = .now
        try? context.save()
    }

    static func deleteMessages(from recordID: UUID, in conversation: AssistantConversation, context: ModelContext) {
        let sorted = sortedMessages(in: conversation)
        guard let startIndex = sorted.firstIndex(where: { $0.id == recordID }) else { return }

        for record in sorted[startIndex...] {
            context.delete(record)
        }
        let removeIDs = Set(sorted[startIndex...].map(\.id))
        conversation.messages.removeAll { removeIDs.contains($0.id) }
        conversation.updatedAt = .now
        try? context.save()
    }
}
