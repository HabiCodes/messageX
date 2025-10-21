//
//  MessageViewModel.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//

import Foundation
import FirebaseFirestore
import SwiftUI

class MessageViewModel: ObservableObject {
    @Published var messages: [Message] = []
    private var listener: ListenerRegistration?
    func listenMessages(between senderID: String, and receiverID: String) {
        listener?.remove()
        let participantsKey = [senderID, receiverID].sorted()
        let db = Firestore.firestore()
        let query = db.collection("messages")
            .whereField("participants", isEqualTo: participantsKey)
            .order(by: "timestamp", descending: false)
        listener = query.addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents else {
                print("❌ Failed to fetch messages: \(error?.localizedDescription ?? "Unknown error")")
                return
            }
            let newMessages = documents.compactMap { doc -> Message? in
                let data = doc.data()
                guard
                    let id = doc.documentID as String?,
                    let senderID = data["senderID"] as? String,
                    let receiverID = data["receiverID"] as? String,
                    let text = data["text"] as? String,
                    let timestamp = data["timestamp"] as? Timestamp,
                    let participants = data["participants"] as? [String]
                else {
                    return nil
                }
                return Message(
                    id: id,
                    senderID: senderID,
                    receiverID: receiverID,
                    text: text,
                    timestamp: timestamp.dateValue(),
                    participants: participants.joined(separator: "-")
                )
            }
            DispatchQueue.main.async {
                withAnimation {
                    self.messages = newMessages
                }
            }
        }
    }
    func listenMessagesGlobally(currentUserID: String, onNewMessage: @escaping (Message) -> Void) {
        Firestore.firestore().collection("messages")
            .whereField("receiverID", isEqualTo: currentUserID)
            .addSnapshotListener { snapshot, error in
                guard let changes = snapshot?.documentChanges else { return }
                for change in changes {
                    if change.type == .added {
                        if let message = try? change.document.data(as: Message.self) {
                            onNewMessage(message)
                        }
                    }
                }
            }
    }

    func sendMessage(from senderID: String, to receiverID: String, text: String, completion :  @escaping (Bool) -> Void) {
        let db = Firestore.firestore()
        let messageID = UUID().uuidString
        let participantsKey = [senderID, receiverID].sorted()

        db.collection("users").document(receiverID).getDocument { snapshot, error in
            if let error = error {
                print("❌ Failed to fetch receiver data: \(error.localizedDescription)")
                return
            }

            guard let userData = snapshot?.data() else {
                print("⚠️ Receiver document is missing.")
                return
            }

            let blockedUsers = userData["blockedUsers"] as? [String] ?? []

            if blockedUsers.contains(senderID) {
                print("🚫 You are blocked by this user. Cannot send message.")
                return
            }

            let data: [String: Any] = [
                "senderID": senderID,
                "receiverID": receiverID,
                "text": text,
                "timestamp": Timestamp(date: Date()),
                "participants": participantsKey
            ]

            db.collection("messages").document(messageID).setData(data) { error in
                if let error = error {
                    print("❌ Failed to send message: \(error.localizedDescription)")
                } else {
                    print("✅ Message sent to \(receiverID)")
                }
            }
        }
    }
    func clearMessages() {
        self.messages = []
    }
    func removeListener() {
        listener?.remove()
        listener = nil
    }
}
