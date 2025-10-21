//
//  Chat.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//

//  Chat.swift
//  messageX

import SwiftUI
import AVFoundation
import FirebaseFirestore
import FirebaseAuth
import Combine

struct ChatView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var chatVM = MessageViewModel()
    @StateObject private var callVM = CallViewModel()

    @State private var messageText = ""
    @State private var showCallSheet = false
    @State private var createdCallID = ""
    @State private var showCenterToast = false
    @State private var centerToastMessage = ""
    @State private var showProfileCard = false

    let receiverID: String
    let receiverName: String

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(gradient: Gradient(colors: [.black, .blue.opacity(0.5), .purple.opacity(0.6)]),
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    messageListView()
                    Divider().background(Color.white.opacity(0.2))
                    messageInputView()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .principal) {
                    HStack(spacing: 8) {
                        Button { showProfileCard.toggle() } label: {
                            if let urlString = authVM.userProfile?.profileImageURL,
                               let url = URL(string: urlString) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .empty:
                                        ProgressView()
                                            .frame(width: 26, height: 26)
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 26, height: 26)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Color.cyan, lineWidth: 1))
                                    case .failure:
                                        Image(systemName: "person.crop.circle.fill")
                                            .resizable()
                                            .frame(width: 26, height: 26)
                                            .foregroundColor(.gray)
                                    @unknown default:
                                        EmptyView()
                                    }
                                }
                            } else {
                                Image(systemName: "person.crop.circle.fill")
                                    .resizable()
                                    .frame(width: 26, height: 26)
                                    .foregroundColor(.gray)
                            }
                        }

                        Text(receiverName)
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                }

                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { requestMicPermissionAndCall() } label: {
                        Image(systemName: "phone.fill")
                            .foregroundColor(.green)
                    }
                }
            }
            .sheet(isPresented: $showProfileCard) {
                SexyFlipCardView(username: receiverName)
            }
            .fullScreenCover(isPresented: $showCallSheet) {
                if !createdCallID.isEmpty {
                    CallView(callID: createdCallID, isCaller: true, otherUserID: receiverID)
                } else {
                    ProgressView("Preparing call…")
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .foregroundColor(.white)
                        .background(Color.black.opacity(0.8))
                }
            }
            .onAppear {
                guard let myUID = authVM.user?.uid else { return }
                chatVM.listenMessages(between: myUID, and: receiverID)
            }
            .onDisappear {
                chatVM.removeListener()
            }
        }
    }

    @ViewBuilder
    private func messageListView() -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(chatVM.messages) { msg in
                        HStack {
                            if msg.senderID == authVM.user?.uid {
                                Spacer()
                                Text(msg.text)
                                    .padding(12)
                                    .background(Color.green.opacity(0.8))
                                    .cornerRadius(16)
                                    .foregroundColor(.white)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            deleteMessage(msg)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            } else {
                                Text(msg.text)
                                    .padding(12)
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(16)
                                    .foregroundColor(.white)
                                Spacer()
                            }
                        }
                        .padding(.horizontal)
                        .transition(.opacity)
                    }
                }
            }
            .onChange(of: chatVM.messages.count) { _ in
                if let lastID = chatVM.messages.last?.id {
                    withAnimation {
                        proxy.scrollTo(lastID, anchor: .bottom)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func messageInputView() -> some View {
        HStack(spacing: 10) {
            TextField("Send a message...", text: $messageText)
                .padding(12)
                .background(Color.white.opacity(0.1))
                .foregroundColor(.white)
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cyan.opacity(0.4)))
            Button { send() } label: {
                Image(systemName: "paperplane.fill")
                    .foregroundColor(.white)
                    .padding(10)
                    .background(Color.green)
                    .clipShape(Circle())
                    .shadow(radius: 4)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 10)
    }

    private func send() {
        guard let myID = authVM.user?.uid,
              !messageText.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        chatVM.sendMessage(from: myID, to: receiverID, text: messageText) { success in
            showToast(success ? "✅ Message Sent" : "❌ Send Failed")
        }
        messageText = ""
    }

    private func deleteMessage(_ msg: Message) {
        guard let id = msg.id else { return }
        Firestore.firestore().collection("messages").document(id).delete { _ in
            chatVM.messages.removeAll { $0.id == id }
        }
    }

    private func requestMicPermissionAndCall() {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
                guard granted else {
                    showToast("⚠️ Microphone permission required")
                    return
                }
                callVM.startCall(to: receiverID) { callID in
                    if let id = callID {
                        createdCallID = id
                        showCallSheet = true
                    } else {
                        showToast("❌ Couldn't initiate call")
                    }
                }
            }
        }
    }

    private func showToast(_ msg: String) {
        centerToastMessage = msg
        withAnimation { showCenterToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation { showCenterToast = false }
        }
    }
}

struct TypingDotsAnimationView1: View {
    @State private var animate = false
    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3) { i in
                Circle()
                    .frame(width: 6, height: 6)
                    .foregroundColor(.cyan)
                    .scaleEffect(animate ? 1.3 : 0.7)
                    .animation(
                        .easeInOut(duration: 0.6)
                            .repeatForever()
                            .delay(Double(i) * 0.2),
                        value: animate
                    )
            }
        }
        .padding(.horizontal, 10)
        .onAppear {
            animate = true
        }
    }
}
