//
//  ChatInboxView.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//

//  ChatInboxView.swift
//  messageX

import SwiftUI
import FirebaseFirestore

struct ChatUser: Identifiable {
    var id: String
    var displayName: String
    var lastMessage: String
    var timestamp: Date
    var newMessageCount: Int = 0
    var isTyping: Bool = false
    var isSeen: Bool = false
    var isSentJustNow: Bool = false
}

struct ChatInboxView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var chatUsers: [ChatUser] = []
    @State private var previousMessageCounts: [String: Int] = [:]
    @State private var readChats: Set<String> = []
    @AppStorage("readChats") private var readChatsData: String = ""

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(chatUsers) { user in
                        NavigationLink(destination:
                            ChatView(receiverID: user.id, receiverName: user.displayName)
                                .environmentObject(authVM)
                                .onAppear {
                                    readChats.insert(user.id)
                                    if let encoded = try? JSONEncoder().encode(readChats) {
                                        readChatsData = String(data: encoded, encoding: .utf8) ?? ""
                                    }
                                }
                        ) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(LinearGradient(colors: [.blue.opacity(0.1), .purple.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .shadow(color: .purple.opacity(0.1), radius: 8, x: 0, y: 4)

                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(user.displayName)
                                            .font(.headline)
                                            .foregroundColor(.white)
                                        Spacer()
                                        Text(user.timestamp, style: .time)
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }

                                    if user.isTyping {
                                        HStack(spacing: 6) {
                                            Text("Typing...")
                                                .font(.callout)
                                                .foregroundColor(.blue)
                                            TypingDotsAnimationView()
                                        }
                                    } else if user.isSentJustNow {
                                        Text("Sent just now")
                                            .font(.callout)
                                            .foregroundColor(.gray)
                                    } else if user.isSeen {
                                        Text("Seen • \(user.lastMessage)")
                                            .font(.callout)
                                            .foregroundColor(.green)
                                    } else {
                                        Text(user.lastMessage)
                                            .font(.callout)
                                            .foregroundColor(.gray)
                                    }

                                    if user.newMessageCount > 0 && !readChats.contains(user.id) {
                                        Text("New Message")
                                            .font(.caption2)
                                            .foregroundColor(.green)
                                            .bold()
                                    }
                                }
                                .padding()
                            }
                            .padding(.horizontal)
                            .transition(.opacity)
                        }
                    }
                }
                .padding(.vertical)
            }
            .background(
                LinearGradient(gradient: Gradient(colors: [.black, .blue, .purple]), startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle("Chats")
            .font(.system(size: 32, weight: .bold, design: .rounded))
            .foregroundStyle(LinearGradient(colors: [.cyan, .purple], startPoint: .leading, endPoint: .trailing))
            .shadow(color: .cyan.opacity(0.5), radius: 10)
        }
        .onAppear {
            if let data = readChatsData.data(using: .utf8),
               let savedSet = try? JSONDecoder().decode(Set<String>.self, from: data) {
                readChats = savedSet
            }
            fetchChats()
        }
    }

    func fetchChats() {
        guard let myID = authVM.user?.uid else { return }

        Firestore.firestore().collection("messages")
            .whereField("participants", arrayContains: myID)
            .addSnapshotListener { snapshot, error in
                guard let documents = snapshot?.documents else { return }

                var chatMap: [String: (String, Date, Int, Bool, Bool, Bool)] = [:]

                for doc in documents {
                    let data = doc.data()
                    let senderID = data["senderID"] as? String ?? ""
                    let receiverID = data["receiverID"] as? String ?? ""
                    let text = data["text"] as? String ?? ""
                    let timestamp = (data["timestamp"] as? Timestamp)?.dateValue() ?? Date()
                    let isSeen = data["seen"] as? Bool ?? false
                    let isTyping = data["typing"] as? Bool ?? false

                    let otherUserID = senderID == myID ? receiverID : senderID
                    let isSentJustNow = senderID == myID && Date().timeIntervalSince(timestamp) < 8

                    if var existing = chatMap[otherUserID] {
                        if timestamp > existing.1 {
                            existing.0 = text
                            existing.1 = timestamp
                            existing.3 = isSeen
                            existing.4 = isTyping
                            existing.5 = isSentJustNow
                        }
                        existing.2 += 1
                        chatMap[otherUserID] = existing
                    } else {
                        chatMap[otherUserID] = (text, timestamp, 1, isSeen, isTyping, isSentJustNow)
                    }
                }

                let receiverIDs = Array(chatMap.keys)
                fetchUsernames(for: receiverIDs) { idToName in
                    withAnimation {
                        self.chatUsers = receiverIDs.compactMap { id in
                            guard let name = idToName[id],
                                  let (message, time, count, seen, typing, justNow) = chatMap[id] else { return nil }

                            let prevCount = previousMessageCounts[id] ?? 0
                            let newMsgCount = max(count - prevCount, 0)

                            return ChatUser(
                                id: id,
                                displayName: name,
                                lastMessage: message,
                                timestamp: time,
                                newMessageCount: newMsgCount,
                                isTyping: typing,
                                isSeen: seen,
                                isSentJustNow: justNow
                            )
                        }.sorted(by: { $0.timestamp > $1.timestamp })

                        for (id, (_, _, count, _, _, _)) in chatMap {
                            self.previousMessageCounts[id] = count
                        }
                    }
                }
            }
    }

    func fetchUsernames(for ids: [String], completion: @escaping ([String: String]) -> Void) {
        let db = Firestore.firestore()
        var idToName: [String: String] = [:]
        let group = DispatchGroup()

        for id in ids {
            group.enter()
            db.collection("users").document(id).getDocument { doc, _ in
                if let data = doc?.data(), let name = data["displayName"] as? String {
                    idToName[id] = name
                }
                group.leave()
            }
        }

        group.notify(queue: .main) {
            completion(idToName)
        }
    }
}

struct TypingDotsAnimationView: View {
    @State private var animate = false
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .frame(width: 6, height: 6)
                    .foregroundColor(.white.opacity(0.7))
                    .scaleEffect(animate ? 1.2 : 0.8)
                    .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(i) * 0.2), value: animate)
            }
        }
        .onAppear { animate = true }
    }
}
