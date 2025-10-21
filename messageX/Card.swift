//
//  ProfieView.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//
import SwiftUI
import FirebaseFirestore

struct SexyFlipCardView: View {
    let username: String

    @State private var flipped = false
    @Namespace private var flipNamespace
    @State private var profileImageURL: String? = nil

    var body: some View {
        ZStack {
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

            ZStack {
                if flipped {
                    backView
                        .matchedGeometryEffect(id: "card", in: flipNamespace)
                        .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                } else {
                    frontView
                        .matchedGeometryEffect(id: "card", in: flipNamespace)
                }
            }
            .frame(width: 300, height: 450)
            .background(.ultraThinMaterial)
            .cornerRadius(30)
            .shadow(color: .pink.opacity(0.6), radius: 20, x: 0, y: 10)
            .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
            .animation(.spring(response: 0.6, dampingFraction: 0.6), value: flipped)
            .onTapGesture {
                withAnimation {
                    flipped.toggle()
                }
            }
            .onAppear {
                fetchUserProfile()
            }
        }
    }

    var frontView: some View {
        VStack(spacing: 16) {
            Text(username)
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(LinearGradient(colors: [.pink, .purple], startPoint: .leading, endPoint: .trailing))

            Text("💬 This will be soon available!")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))

            HStack(spacing: 20) {
                VStack {
                    Text("").font(.title2).fontWeight(.bold)
                    Text("").font(.caption).foregroundColor(.gray)
                }
                VStack {
                    Text("").font(.title2).fontWeight(.bold)
                    Text("").font(.caption).foregroundColor(.gray)
                }
                VStack {
                    Text("").font(.title2).fontWeight(.bold)
                    Text("").font(.caption).foregroundColor(.gray)
                }
            }
            .padding(.top, 10)

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            LinearGradient(colors: [.purple.opacity(0.8), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 30)
                .stroke(LinearGradient(colors: [.pink, .purple], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2)
        )
    }

    var backView: some View {
        ZStack {
            LinearGradient(colors: [.black, .purple], startPoint: .top, endPoint: .bottom)

            if let urlString = profileImageURL, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white))
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 260, height: 360)
                            .clipShape(RoundedRectangle(cornerRadius: 30))
                            .overlay(
                                RoundedRectangle(cornerRadius: 30)
                                    .stroke(.white.opacity(0.3), lineWidth: 1)
                            )
                            .shadow(color: .purple.opacity(0.5), radius: 15, x: 0, y: 10)
                    case .failure(_):
                        Image(systemName: "person.crop.circle.badge.exclamationmark")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 100, height: 100)
                            .foregroundColor(.gray)
                    @unknown default:
                        EmptyView()
                    }
                }
                .padding()
            } else {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 100, height: 100)
                    .foregroundColor(.gray)
                    .padding()
            }
        }
    }

    private func fetchUserProfile() {
        let db = Firestore.firestore()
        db.collection("users")
            .whereField("displayName", isEqualTo: username)
            .getDocuments { snapshot, error in
                guard let documents = snapshot?.documents, let doc = documents.first else {
                    print("User not found")
                    return
                }
                self.profileImageURL = doc.data()["profileImageURL"] as? String
            }
    }
}
