//
//  profileimageuploder.swift
//  messageX
//
//  Created by Habishek B on 02/07/25.
//

import Foundation
import SwiftUI
import PhotosUI
import FirebaseFirestore
import FirebaseAuth

struct ProfileImageUploaderView: View {
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var isUploading = false
    @State private var uploadMessage = ""

    var body: some View {
        VStack(spacing: 20) {
            // 👤 Display Selected Image
            if let image = selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 180, height: 180)
                    .clipShape(Circle())
                    .shadow(radius: 10)
            } else {
                Circle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 180, height: 180)
                    .overlay(
                        Image(systemName: "person.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 80, height: 80)
                            .foregroundColor(.gray)
                    )
            }

            // 📷 Picker Button
            PhotosPicker("Select Profile Image", selection: $selectedItem, matching: .images)
                .buttonStyle(.borderedProminent)

            // ⏳ Uploading Indicator
            if isUploading {
                ProgressView("Uploading...")
            }

            // 📢 Message
            Text(uploadMessage)
                .foregroundColor(.cyan)
                .font(.subheadline)
        }
        .padding()
        .onChange(of: selectedItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    self.selectedImage = image
                    uploadToCloudinaryAndSaveToFirestore(image: image)
                }
            }
        }
    }

    // ☁️ Upload to Cloudinary and Save URL
    private func uploadToCloudinaryAndSaveToFirestore(image: UIImage) {
        isUploading = true
        uploadMessage = "Updating profile image..."

        CloudinaryImageUploader.uploadImage(image) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let imageURL):
                    self.uploadMessage = "✅ Uploaded!"
                    saveImageURLToFirestore(imageURL)
                case .failure(let error):
                    self.uploadMessage = "❌ Upload failed: \(error.localizedDescription)"
                    self.isUploading = false
                }
            }
        }
    }

    // 🔥 Save to Firestore using correct field name
    private func saveImageURLToFirestore(_ url: String) {
        guard let uid = Auth.auth().currentUser?.uid else {
            self.uploadMessage = "User not logged in."
            self.isUploading = false
            return
        }

        let db = Firestore.firestore()
        db.collection("users").document(uid).setData([
            "profileImageURL": url  // ✅ Correct field for your model
        ], merge: true) { error in
            if let error = error {
                self.uploadMessage = "❌ Firestore error: \(error.localizedDescription)"
            } else {
                self.uploadMessage = "✅ Saved in Firestore!"
            }
            self.isUploading = false
        }
    }
}
