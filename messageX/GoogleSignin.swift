//
//  GoogleSignin.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//

import SwiftUI
import FirebaseAuth
import GoogleSignIn
import FirebaseCore
import FirebaseFirestore
import Combine

struct UserProfile: Codable {
    @DocumentID var uid: String?
    var displayName: String
    var profileImageURL: String
}

class AuthViewModel: ObservableObject {
    @Published var user: User? = Auth.auth().currentUser
    @Published var isAuthenticated: Bool = false
    @Published var userID: String? = nil
    @Published var userProfile: AppUserProfile? = nil

    private var cancellables = Set<AnyCancellable>()

    init() {
        self.user = Auth.auth().currentUser
        self.isAuthenticated = self.user != nil

        $user
            .map { $0 != nil }
            .receive(on: DispatchQueue.main)
            .assign(to: \.isAuthenticated, on: self)
            .store(in: &cancellables)
    }

    // ✅ Google Sign-In
    func signInWithGoogle() {
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            print("❌ Missing clientID")
            return
        }

        let config = GIDConfiguration(clientID: clientID)

        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            print("❌ No root view controller")
            return
        }

        GIDSignIn.sharedInstance.configuration = config

        GIDSignIn.sharedInstance.signIn(withPresenting: rootVC) { result, error in
            if let error = error {
                print("❌ Google Sign-In failed: \(error.localizedDescription)")
                return
            }

            guard let googleUser = result?.user else {
                print("❌ No Google user found")
                return
            }

            let idToken = googleUser.idToken?.tokenString ?? ""
            let accessToken = googleUser.accessToken.tokenString

            let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)

            Auth.auth().signIn(with: credential) { result, error in
                if let error = error {
                    print("❌ Firebase Sign-In failed: \(error.localizedDescription)")
                    return
                }

                guard let user = result?.user else { return }

                DispatchQueue.main.async {
                    self.user = user
                }

                // 🧠 Save profile to Firestore
                let profile = UserProfile(
                    uid: user.uid,
                    displayName: user.displayName ?? "No Name",
                    profileImageURL: user.photoURL?.absoluteString ?? ""
                )

                let db = Firestore.firestore()
                let userRef = db.collection("users").document(user.uid)

                userRef.getDocument { docSnapshot, error in
                    if let doc = docSnapshot, doc.exists {
                        print("✅ Firestore user already exists")
                    } else {
                        do {
                            try userRef.setData(from: profile) { error in
                                if let error = error {
                                    print("❌ Firestore save error: \(error.localizedDescription)")
                                } else {
                                    print("✅ Firestore profile saved")
                                }
                            }
                        } catch {
                            print("❌ Encoding profile failed: \(error.localizedDescription)")
                        }
                    }
                }
            }
        }
    }

    // 🧠 Email/Password Login
    func login(email: String, password: String, completion: @escaping (Bool) -> Void) {
        Auth.auth().signIn(withEmail: email, password: password) { result, error in
            if let user = result?.user {
                DispatchQueue.main.async {
                    self.user = user
                }
                completion(true)
            } else {
                print("❌ Login error: \(error?.localizedDescription ?? "Unknown error")")
                completion(false)
            }
        }
    }

    // 🆕 Email/Password Signup
    func signup(email: String, password: String, completion: @escaping (Bool) -> Void) {
        Auth.auth().createUser(withEmail: email, password: password) { result, error in
            if let user = result?.user {
                DispatchQueue.main.async {
                    self.user = user
                }
                completion(true)
            } else {
                print("❌ Signup error: \(error?.localizedDescription ?? "Unknown error")")
                completion(false)
            }
        }
    }

    // 🔓 Logout
    func signOut() {
        do {
            try Auth.auth().signOut()
            DispatchQueue.main.async {
                self.user = nil
            }
        } catch {
            print("❌ Error signing out: \(error.localizedDescription)")
        }
    }

    // 🔍 Check Profile Existence
    func checkIfUserHasProfile(completion: @escaping (Bool) -> Void) {
        guard let uid = user?.uid else {
            completion(false)
            return
        }

        Firestore.firestore().collection("users").document(uid).getDocument { snapshot, _ in
            if let data = snapshot?.data(), !data.isEmpty {
                completion(true)
            } else {
                completion(false)
            }
        }
    }

    // 🚫 Block User
    func blockUser(blockedUserID: String) {
        guard let myID = user?.uid else { return }

        let ref = Firestore.firestore().collection("users").document(myID)

        ref.updateData([
            "blockedUsers": FieldValue.arrayUnion([blockedUserID])
        ]) { error in
            if let error = error {
                print("❌ Block user failed: \(error)")
            } else {
                print("✅ User blocked")
            }
        }
    }

    // ✅ Check if a User is Blocked
    func isUserBlocked(_ userID: String, completion: @escaping (Bool) -> Void) {
        guard let myID = user?.uid else {
            completion(false)
            return
        }

        let ref = Firestore.firestore().collection("users").document(myID)

        ref.getDocument { snapshot, error in
            if let error = error {
                print("❌ Fetch blocked list failed: \(error)")
                completion(false)
            } else if let data = snapshot?.data(),
                      let blocked = data["blockedUsers"] as? [String] {
                completion(blocked.contains(userID))
            } else {
                completion(false)
            }
        }
    }

    // ✅ Unblock User
    func unblockUser(blockedUserID: String) {
        guard let myID = user?.uid else { return }

        let ref = Firestore.firestore().collection("users").document(myID)

        ref.updateData([
            "blockedUsers": FieldValue.arrayRemove([blockedUserID])
        ]) { error in
            if let error = error {
                print("❌ Unblock failed: \(error)")
            } else {
                print("✅ User unblocked")
            }
        }
    }
}
