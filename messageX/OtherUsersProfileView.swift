//
//  OtherUsersProfileView.swift
//  messageX
//
//  Created by Habishek B on 25/06/25.
//

import SwiftUI
import FirebaseFirestore

struct OtherUserProfileView: View {
    let user: AppUserProfile

    @EnvironmentObject var authVM: AuthViewModel
    @State private var navigateToChat = false
    @State private var isBlocked = false
    @State private var checkDone = false

    var body: some View {
        NavigationStack {
            ZStack {
                // 🌈 Gradient Background
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(hue: 0.85, saturation: 0.7, brightness: 1.0),
                        Color.purple.opacity(0.85),
                        Color(hue: 0.6, saturation: 0.9, brightness: 0.95),
                        Color.cyan.opacity(0.9)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 24) {
                    // 👤 Profile Image
                    if let urlString = user.profileImageURL, let url = URL(string: urlString) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                                    .frame(width: 100, height: 100)
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 100, height: 100)
                                    .clipShape(Circle())
                            case .failure:
                                Image(systemName: "person.circle.fill")
                                    .resizable()
                                    .frame(width: 100, height: 100)
                                    .foregroundColor(.gray)
                            @unknown default:
                                EmptyView()
                            }
                        }
                    } else {
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .frame(width: 100, height: 100)
                            .foregroundColor(.white.opacity(0.9))
                    }

                    // 🧠 Name
                    Text(user.displayName)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    // 📖 Bio
                    if !user.bio.isEmpty {
                        Text(user.bio)
                            .font(.callout)
                            .foregroundColor(.white.opacity(0.9))
                            .padding()
                            .background(.ultraThinMaterial)
                            .cornerRadius(20)
                            .frame(maxWidth: 300)
                            .multilineTextAlignment(.center)
                    }

                    Spacer()

                    if checkDone {
                        if isBlocked {
                            Text("🚫 You blocked this user.")
                                .foregroundColor(.red)
                        } else {
                            // ✅ Chat Button
                            Button(action: {
                                navigateToChat = true
                            }) {
                                Text("Message")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.blue.opacity(0.9))
                                    .cornerRadius(15)
                                    .padding(.horizontal, 30)
                                    .shadow(radius: 5)
                            }
                        }

                        // 🔒 Block/Unblock
                        Button(action: {
                            if isBlocked {
                                authVM.unblockUser(blockedUserID: user.id ?? "")
                                isBlocked = false
                            } else {
                                authVM.blockUser(blockedUserID: user.id ?? "")
                                isBlocked = true
                            }
                        }) {
                            Text(isBlocked ? "Unblock" : "Block")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(isBlocked ? Color.green : Color.red)
                                .cornerRadius(15)
                                .padding(.horizontal, 30)
                                .shadow(radius: 5)
                        }
                    } else {
                        ProgressView("Checking...")
                            .foregroundColor(.white)
                    }

                    Spacer()
                }
                .padding()
                .onAppear {
                    checkIfUserIsBlocked()
                }
                .animation(.easeInOut, value: isBlocked)
            }
            .navigationTitle("User Profile")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $navigateToChat) {
                ChatView(receiverID: user.id ?? "", receiverName: user.displayName)
                    .environmentObject(authVM)
            }
        }
    }

    // ✅ Check if this user is blocked
    func checkIfUserIsBlocked() {
        guard let myID = authVM.user?.uid, let otherID = user.id else {
            self.checkDone = true
            return
        }

        Firestore.firestore().collection("users").document(myID).getDocument { doc, error in
            if let data = doc?.data(), let blocked = data["blockedUsers"] as? [String] {
                self.isBlocked = blocked.contains(otherID)
            } else {
                self.isBlocked = false
            }
            self.checkDone = true
        }
    }
}
