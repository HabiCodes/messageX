//
//  ProfileSetUp.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//
import SwiftUI
import FirebaseFirestore
import PhotosUI

struct ProfileSetupView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var name = ""
    @State private var about = ""
    @State private var username = ""
    @State private var profileImage: UIImage?
    @State private var selectedItem: PhotosPickerItem?
    @State private var isLoading = false
    @Environment(\.dismiss) var dismiss
    @State private var showToast = false
    @State private var toastMessage = ""

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.blue.opacity(0.8), Color.purple.opacity(0.9)], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            VStack {
                Spacer()

                VStack(spacing: 20) {
                    Text("Edit Profile")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    // 👤 Profile Image Picker
                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        ZStack {
                            if let image = profileImage {
                                Image(uiImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 120, height: 120)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                                    .shadow(radius: 10)
                            } else {
                                Circle()
                                    .fill(Color.white.opacity(0.2))
                                    .frame(width: 120, height: 120)
                                    .overlay(
                                        Image(systemName: "camera.fill")
                                            .font(.system(size: 30))
                                            .foregroundColor(.white)
                                    )
                            }
                        }
                    }
                    .onChange(of: selectedItem) { newItem in
                        if let newItem {
                            Task {
                                do {
                                    if let data = try await newItem.loadTransferable(type: Data.self),
                                       let uiImage = UIImage(data: data) {
                                        self.profileImage = uiImage
                                        uploadToCloudinary(uiImage)
                                    }
                                } catch {
                                    print("❌ Image load error: \(error.localizedDescription)")
                                }
                            }
                        }
                    }

                    // 📝 Form Fields
                    VStack(spacing: 14) {
                        TextField("Your name", text: $name)
                        TextField("Username", text: $username)
                        TextField("About you", text: $about)
                    }
                    .padding(.horizontal)
                    .frame(width: 300)
                    .textFieldStyle(.roundedBorder)

                    // 💾 Save Button
                    Button(action: saveProfile) {
                        Text("Save Profile")
                            .font(.headline)
                            .padding()
                            .frame(width: 200)
                            .background(Color.purple)
                            .foregroundColor(.white)
                            .clipShape(Capsule())
                            .shadow(radius: 5)
                    }

                    if isLoading {
                        ProgressView()
                            .tint(.white)
                    }
                }
                .padding()
                .background(.ultraThinMaterial.opacity(0.8))
                .clipShape(RoundedRectangle(cornerRadius: 40, style: .continuous))
                .frame(width: 350)
                .padding(.bottom, 40)

                Spacer()
            }
            .padding()
        }
        .overlay(
            Group {
                if showToast {
                    Text(toastMessage)
                        .padding()
                        .background(.ultraThinMaterial)
                        .foregroundColor(.primary)
                        .cornerRadius(12)
                        .transition(.opacity)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                showToast = false
                            }
                        }
                }
            }
            .animation(.easeInOut, value: showToast)
            .padding(.bottom, 100),
            alignment: .bottom
        )

        .onAppear(perform: loadUserProfile)
    }

    // 🔄 Upload to Cloudinary
    func uploadToCloudinary(_ uiImage: UIImage) {
        guard let uid = authVM.user?.uid else { return }
        isLoading = true

        CloudinaryImageUploader.uploadImage(uiImage) { result in
            DispatchQueue.main.async {
                self.isLoading = false
            }

            switch result {
            case .success(let urlString):
                Firestore.firestore().collection("users").document(uid).updateData([
                    "profileImageURL": urlString
                ]) { error in
                    if let error = error {
                        print("❌ Firestore update error: \(error.localizedDescription)")
                    } else {
                        print("✅ Image URL saved to Firestore")
                    }
                }
            case .failure(let error):
                print("❌ Cloudinary upload error: \(error.localizedDescription)")
            }
        }
    }

    // 🧠 Load Existing Profile
    func loadUserProfile() {
        guard let uid = authVM.user?.uid else { return }

        Firestore.firestore().collection("users").document(uid).getDocument { snapshot, error in
            if let data = snapshot?.data() {
                DispatchQueue.main.async {
                    self.name = data["displayName"] as? String ?? ""
                    self.about = data["bio"] as? String ?? ""
                    self.username = data["username"] as? String ?? ""
                }

                if let urlString = data["profileImageURL"] as? String,
                   let url = URL(string: urlString) {
                    URLSession.shared.dataTask(with: url) { data, _, _ in
                        if let data = data, let image = UIImage(data: data) {
                            DispatchQueue.main.async {
                                self.profileImage = image
                            }
                        }
                    }.resume()
                }
            }
        }
    }

    // 💾 Save Name, Username, Bio
    func saveProfile() {
        guard let uid = authVM.user?.uid else { return }
        isLoading = true

        let profile = AppUserProfile(id: uid, displayName: name, bio: about, username: username)

        do {
            try Firestore.firestore().collection("users").document(uid).setData(from: profile, merge: true)

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                isLoading = false
                toastMessage = "✅ Changes saved!"
                showToast = true

                // Auto-dismiss view after showing toast
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    dismiss()
                }
            }
        } catch {
            isLoading = false
            toastMessage = "❌ Error saving profile"
            showToast = true
            print("❌ Error saving profile: \(error.localizedDescription)")
        }
    }

}


#Preview {
    ProfileSetupView()
        .environmentObject(AuthViewModel())
}

