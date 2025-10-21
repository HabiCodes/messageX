//
//  callservise.swift
//  messageX
//
//  Created by Habishek B on 29/06/25.
//


import Foundation
import FirebaseFirestore
import WebRTC

class CallService: ObservableObject {
    private var db = Firestore.firestore()

    // MARK: - Create a New Call Session
    func createCallSession(callerID: String, receiverID: String, completion: @escaping (String?) -> Void) {
        let callID = UUID().uuidString
        let callData: [String: Any] = [
            "callerID": callerID,
            "receiverID": receiverID,
            "isActive": true,
            "isAccepted": false,
            "isEnded": false,
            "timestamp": FieldValue.serverTimestamp()
        ]

        db.collection("calls").document(callID).setData(callData) { error in
            if let error = error {
                print("❌ Failed to create call session: \(error.localizedDescription)")
                completion(nil)
            } else {
                print("📞 Call created with ID: \(callID)")
                completion(callID)
            }
        }
    }

    // MARK: - Listen for Call Acceptance or End
    func listenForCallAcceptance(callID: String, onAccepted: @escaping () -> Void, onEnded: @escaping () -> Void) {
        guard !callID.isEmpty else {
            print("❌ Cannot listen: callID is empty!")
            return
        }

        db.collection("calls").document(callID).addSnapshotListener { snapshot, error in
            guard let data = snapshot?.data(), error == nil else {
                print("❌ Failed to listen for call changes: \(error?.localizedDescription ?? "Unknown error")")
                return
            }

            let isAccepted = data["isAccepted"] as? Bool ?? false
            let isEnded = data["isEnded"] as? Bool ?? false

            print("🔄 Firestore Call Update: isAccepted = \(isAccepted), isEnded = \(isEnded)")

            if isEnded {
                print("📴 Call was ended.")
                onEnded()
            } else if isAccepted {
                print("✅ Call was accepted.")
                onAccepted()
            }
        }
    }

    // MARK: - Accept a Call
    func acceptCall(callID: String) {
        guard !callID.isEmpty else {
            print("❌ Cannot accept: callID is empty!")
            return
        }

        let updates: [String: Any] = [
            "isAccepted": true,
            "acceptedAt": FieldValue.serverTimestamp(),
            "active": true
        ]

        db.collection("calls").document(callID).updateData(updates) { error in
            if let error = error {
                print("❌ Failed to accept call: \(error.localizedDescription)")
            } else {
                print("✅ Call marked as accepted and active.")
            }
        }
    }

    // MARK: - End a Call
    func endCall(callID: String, reason: String = "ended") {
        guard !callID.isEmpty else {
            print("❌ Cannot end: callID is empty!")
            return
        }

        let updates: [String: Any] = [
            "isEnded": true,
            "endedReason": reason,
            "endedAt": FieldValue.serverTimestamp(),
            "isAccepted": false
        ]

        db.collection("calls").document(callID).updateData(updates) { error in
            if let error = error {
                print("❌ Failed to end call: \(error.localizedDescription)")
            } else {
                print("✅ Call ended with reason: \(reason)")
            }
        }
    }

    // MARK: - Log Call to Call History
    func logCall(callerID: String, receiverID: String, isIncoming: Bool, wasAccepted: Bool, reason: String = "ended") {
        let currentUserID = isIncoming ? receiverID : callerID
        let otherUserID = isIncoming ? callerID : receiverID

        let callLog: [String: Any] = [
            "callerID": callerID,
            "receiverID": receiverID,
            "isIncoming": isIncoming,
            "wasAccepted": wasAccepted,
            "endedReason": reason,
            "timestamp": Timestamp(date: Date()),
            "withUserID": otherUserID
        ]

        db.collection("users")
            .document(currentUserID)
            .collection("callHistory")
            .addDocument(data: callLog) { error in
                if let error = error {
                    print("❌ Failed to log call: \(error.localizedDescription)")
                } else {
                    print("📞 Call history logged for \(currentUserID)")
                }
            }
    }

    // MARK: - Fetch Call History
    func fetchCallHistory(for userID: String, completion: @escaping ([CallHistoryEntry]) -> Void) {
        db.collection("users")
            .document(userID)
            .collection("callHistory")
            .order(by: "timestamp", descending: true)
            .getDocuments { snapshot, error in
                if let docs = snapshot?.documents {
                    let history = docs.compactMap { doc -> CallHistoryEntry? in
                        try? doc.data(as: CallHistoryEntry.self)
                    }
                    completion(history)
                } else {
                    print("❌ Failed to fetch history: \(error?.localizedDescription ?? "Unknown error")")
                    completion([])
                }
            }
    }
    func updateCallStatus(callID: String, status: String) {
        Firestore.firestore().collection("calls").document(callID).updateData([
            "status": status
        ]) { error in
            if let error = error {
                print("❌ Failed to update status: \(error.localizedDescription)")
            } else {
                print("📡 Status updated to: \(status)")
            }
        }
    }

}
