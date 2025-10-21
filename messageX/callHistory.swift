//
//  makecall.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//


import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct CallHistoryEntry: Identifiable, Codable {
    var id: String
    var callerID: String
    var receiverID: String
    var isIncoming: Bool
    var wasAccepted: Bool
    var timestamp: Date
    var withUserID: String
    var withUserName: String?
}

struct CallHistoryView: View {
    @State private var callHistory: [CallHistoryEntry] = []
    @State private var showDeleteAlert = false
    @State private var entryToDelete: CallHistoryEntry?

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [.black, .blue.opacity(0.5)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Text("Call History")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    List {
                        ForEach(callHistory) { entry in
                            HStack {
                                Image(systemName: entry.isIncoming ? "phone.arrow.down.left.fill" : "phone.arrow.up.right.fill")
                                    .foregroundColor(entry.wasAccepted ? .green : .red)

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(entry.withUserName ?? entry.withUserID)
                                        .font(.headline)
                                        .foregroundColor(.white)

                                    Text(formattedDate(entry.timestamp))
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.7))
                                }

                                Spacer()

                                if entry.wasAccepted {
                                    Image(systemName: "phone.fill")
                                        .foregroundColor(.green)
                                } else {
                                    Text("Missed")
                                        .foregroundColor(.red)
                                        .font(.caption)
                                }
                            }
                            .padding(10)
                            .background(LinearGradient(colors: [.blue.opacity(0.2), .purple.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .contextMenu {
                                Button(role: .destructive) {
                                    entryToDelete = entry
                                    showDeleteAlert = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
                .padding()
            }
        }
        .onAppear {
            fetchCallLog()
        }
        .alert("Delete Call History?", isPresented: $showDeleteAlert, presenting: entryToDelete) { entry in
            Button("Delete", role: .destructive) {
                deleteCall(entryID: entry.id)
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("This action cannot be undone.")
        }
    }

    func fetchCallLog() {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("calls")
            .order(by: "timestamp", descending: true)
            .getDocuments { snapshot, error in
                if let error = error {
                    print("❌ Error: \(error.localizedDescription)")
                    return
                }

                guard let docs = snapshot?.documents else {
                    return
                }

                var entries: [CallHistoryEntry] = []
                let dispatchGroup = DispatchGroup()

                for doc in docs {
                    let data = doc.data()

                    let callerID = data["callerID"] as? String ?? ""
                    let receiverID = data["receiverID"] as? String ?? ""
                    let isIncoming = receiverID == userID
                    let wasAccepted = data["isAccepted"] as? Bool ?? false
                    let timestamp = (data["timestamp"] as? Timestamp)?.dateValue() ?? Date()

                    guard callerID == userID || receiverID == userID else {
                        continue
                    }

                    let withID = isIncoming ? callerID : receiverID
                    var entry = CallHistoryEntry(
                        id: doc.documentID,
                        callerID: callerID,
                        receiverID: receiverID,
                        isIncoming: isIncoming,
                        wasAccepted: wasAccepted,
                        timestamp: timestamp,
                        withUserID: withID,
                        withUserName: nil
                    )

                    dispatchGroup.enter()
                    db.collection("users").document(withID).getDocument { userDoc, _ in
                        if let userData = userDoc?.data(), let name = userData["displayName"] as? String {
                            entry.withUserName = name
                        }
                        entries.append(entry)
                        dispatchGroup.leave()
                    }
                }

                dispatchGroup.notify(queue: .main) {
                    self.callHistory = entries.sorted { $0.timestamp > $1.timestamp }
                }
            }
    }

    func deleteCall(entryID: String) {
        let db = Firestore.firestore()
        db.collection("calls").document(entryID).delete { error in
            if let error = error {
                print("❌ Failed to delete: \(error.localizedDescription)")
                return
            }
            callHistory.removeAll { $0.id == entryID }
        }
    }

    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
