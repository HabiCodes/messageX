//
//  ViewControl.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//

import SwiftUI
import FirebaseFirestore

struct MainTabView: View {
    @State private var selectedTab = "home"
    @EnvironmentObject var authVM: AuthViewModel
    @State private var showIncomingCall = false
    @State private var incomingCallID = ""
    @State private var callerID = ""
    @StateObject private var chatVM = MessageViewModel()
    @State private var showMessageBanner = false
    @State private var incomingMessageText = ""


    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ZStack {
                    switch selectedTab {
                    case "home":
                        ChatInboxView().environmentObject(authVM)
                    case "search":
                        SearchUserView()
                    case "call":
                        CallHistoryView()
                    case "profile":
                        UserSummaryView()
                    default:
                        ChatInboxView().environmentObject(authVM)
                    }
                    if showMessageBanner {
                        VStack {
                            HStack {
                                Text("📩 \(incomingMessageText)")
                                    .padding()
                                    .background(Color.cyan)
                                    .foregroundColor(.black)
                                    .cornerRadius(10)
                                    .shadow(radius: 10)
                                Spacer()
                            }
                            .padding(.top, 50)
                            .padding(.horizontal)
                            Spacer()
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(999)
                    }


                    // Show Incoming Call Banner as Overlay
                    if showIncomingCall {
                        IncomingCallBanner(callID: incomingCallID, callerID: callerID) {
                            showIncomingCall = false
                        }
                        .zIndex(1000)
                    }
                }
                .onAppear {
                    listenForIncomingCalls()
                }

                Divider()
                hbarView(selectedTab: $selectedTab)
            }
            .ignoresSafeArea()
        }
    }

    private func listenForIncomingCalls() {
        guard let myID = authVM.user?.uid else { return }

        Firestore.firestore().collection("calls")
            .whereField("receiverID", isEqualTo: myID)
            .whereField("isAccepted", isEqualTo: false)
            .whereField("isEnded", isEqualTo: false)
            .addSnapshotListener { snapshot, error in
                guard let documents = snapshot?.documents else { return }
                for doc in documents {
                    let data = doc.data()
                    self.incomingCallID = doc.documentID
                    self.callerID = data["callerID"] as? String ?? ""
                    self.showIncomingCall = true
                }
            }
        guard let myID = authVM.user?.uid else { return }
        chatVM.listenMessagesGlobally(currentUserID: myID) { message in
            // Show banner only if message is from another user
            if message.senderID != myID {
                incomingMessageText = message.text
                withAnimation {
                    showMessageBanner = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                    withAnimation {
                        showMessageBanner = false
                    }
                }
            }
        }

    }
}

struct hbarView: View {
    @Binding var selectedTab: String

    var body: some View {
        HStack {
            tabButton(icon: "house.fill", label: "Home", tag: "home")
            Spacer()
            
            Spacer()
            tabButton(icon: "magnifyingglass", label: "Search", tag: "search")
            Spacer()
        
            Spacer()
            tabButton(icon: "phone.fill", label: "Call", tag: "call")
            Spacer()
            
            Spacer()
            tabButton(icon: "person.circle.fill", label: "Profile", tag: "profile")
            Spacer()
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 2)
        .background(
            Color.black
                .frame(width: 450)
                    
        )
        .padding(.bottom, -1)
        .padding(.horizontal,18)
    }

    func tabButton(icon: String, label: String, tag: String) -> some View {
        Button(action: {
            selectedTab = tag
        }) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                Text(label.capitalized)
                    .font(.footnote)
            }
            .foregroundColor(selectedTab == tag ? Color.blue : Color.white.opacity(0.8))
        }
    }
}

//#Preview {
//    ZStack {
//        Color.black.edgesIgnoringSafeArea(.all)
//        VStack {
//            Spacer()
//            hbarView()
//        }
//    }
//}


struct BlurView: UIViewRepresentable {
    var style: UIBlurEffect.Style

    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: UIBlurEffect(style: style))
    }

    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {}
}

#Preview {
    MainTabView()
        .environmentObject(AuthViewModel()) // Provide the required environment object
        .background(Color.white) // Optional: for better contrast in preview
}
