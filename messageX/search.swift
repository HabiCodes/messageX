//
//  search.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//
//  ChatInboxView.swift
//  messageX

import SwiftUI
import FirebaseFirestore
import FirebaseAuth

class SearchViewModel: ObservableObject {
    @Published var allUsers: [AppUserProfile] = []
    @Published var searchText: String = ""
    @Published var filteredUsers: [AppUserProfile] = []

    private var db = Firestore.firestore()

    init() {
        fetchUsers()
    }

    func fetchUsers() {
        db.collection("users").getDocuments { snapshot, error in
            if let error = error {
                print("❌ Failed to fetch users: \(error)")
                return
            }

            self.allUsers = snapshot?.documents.compactMap { doc in
                try? doc.data(as: AppUserProfile.self)
            } ?? []

            self.applyFilter()
        }
    }

    func applyFilter() {
        guard let currentUID = Auth.auth().currentUser?.uid else {
            filteredUsers = []
            return
        }

        if searchText.isEmpty {
            filteredUsers = []
        } else {
            filteredUsers = allUsers.filter {
                $0.displayName.lowercased().contains(searchText.lowercased()) &&
                $0.id != currentUID
            }
        }
    }
}

struct SearchUserView: View {
    @StateObject var vm = SearchViewModel()
    @State private var selectedUser: AppUserProfile?
    @State private var navigate = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(gradient: Gradient(colors: [.black, .blue, .purple]), startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Spacer(minLength: 60)

                    TextField("🔎 Search IDs...", text: $vm.searchText)
                        .padding()
                        .background(.ultraThinMaterial)
                        .cornerRadius(16)
                        .shadow(color: .blue.opacity(0.4), radius: 8, x: 0, y: 4)
                        .padding(.horizontal)
                        .onChange(of: vm.searchText) { _ in
                            vm.applyFilter()
                        }

                    if vm.filteredUsers.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: vm.searchText.isEmpty ? "magnifyingglass" : "questionmark.circle")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 60, height: 60)
                                .foregroundColor(.white.opacity(0.2))
                                .padding()

                            Text(vm.searchText.isEmpty ? "Start Typing to Scan " : "No  Matches Found")
                                .foregroundColor(.white.opacity(0.6))
                                .font(.headline)
                        }
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 16) {
                                ForEach(vm.filteredUsers) { user in
                                    Button(action: {
                                        self.selectedUser = user
                                        self.navigate = true
                                    }) {
                                        HStack(spacing: 16) {
                                                if let urlString = user.profileImageURL,
                                                let url = URL(string: urlString) {
                                                AsyncImage(url: url) { phase in
                                                        switch phase {
                                                         case .success(let image):
                                                        image
                                                        .resizable()
                                                        .scaledToFill()
                                                        .frame(width: 44, height: 44)
                                                        .clipShape(Circle())
                                                        .shadow(radius: 3)
                                                        case .failure(_):
                                                        Image(systemName: "person.crop.circle.badge.exclam")
                                                        .resizable()
                                                        .frame(width: 44, height: 44)
                                                        .foregroundColor(.gray)
                                                    default:
                                                        ProgressView()
                                                        .frame(width: 44, height: 44)
                                                        }
                                                    }
                                                    } else {
                                                        Image(systemName: "person.circle.fill")
                                                            .resizable()
                                                            .frame(width: 44, height: 44)
                                                            .foregroundColor(.cyan)
                                                    }

                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(user.username)
                                                    .font(.headline)
                                                    .foregroundColor(.white)

                                                if !user.displayName.isEmpty {
                                                    Text(user.displayName)
                                                        .font(.caption)
                                                        .foregroundColor(.white.opacity(0.7))
                                                }
                                            }
                                            Spacer()
                                        }
                                        .padding()
                                        .background(
                                            RoundedRectangle(cornerRadius: 18)
                                                .fill(.ultraThinMaterial)
                                                .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
                                        )
                                        .padding(.horizontal)
                                    }
                                }
                            }
                            .padding(.vertical)
                        }
                    }
                }

                NavigationLink(
                    destination: selectedUser.map { OtherUserProfileView(user: $0) },
                    isActive: $navigate,
                    label: {
                        EmptyView()
                    }
                )
            }
            .navigationTitle(" Search 🌐")
            .foregroundStyle(Color.white)
        }
    }
}
