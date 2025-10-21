//
//  LANserver.swift
//  messageX
//
//  Created by Habishek on 21/10/25.
//

struct Message: Codable, Identifiable {
    let id: Int?
    let senderId: Int
    let receiverId: Int
    let message: String
    let timestamp: String
    let isRead: Bool
    let senderUsername: String?
    let receiverUsername: String?

    enum CodingKeys: String, CodingKey {
        case id
        case senderId = "sender_id"
        case receiverId = "receiver_id"
        case message, timestamp
        case isRead = "is_read"
        case senderUsername = "sender_username"
        case receiverUsername = "receiver_username"
    }
}

struct Conversation: Codable, Identifiable {
    let id: Int
    let username: String
    let email: String
    let lastMessageTime: String

    enum CodingKeys: String, CodingKey {
        case id, username, email
        case lastMessageTime = "last_message_time"
    }
}

struct MessagesResponse: Codable {
    let success: Bool
    let messages: [Message]
}

struct MessageResponse: Codable {
    let success: Bool
    let message: String
    let messageId: Int?
}

struct ConversationsResponse: Codable {
    let success: Bool
    let conversations: [Conversation]
}
