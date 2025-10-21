//
//  UserProfileView.swift
//  messageX
//
//  Created by Habishek B on 25/06/25.
//
import SwiftUI
import Firebase
import FirebaseFirestore
import PhotosUI
import UniformTypeIdentifiers
import AVKit


struct UserSummaryView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var profile: AppUserProfile? = nil
    @State private var showsettings: Bool = false
    @State private var showMediaPicker = false
    @State private var selectedMediaURL: URL? = nil

    var body: some View {
        NavigationView {
            ZStack {
                // 🌈 Futuristic Gradient Background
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

                ScrollView {
                    VStack(spacing: 24) {
                        // 👤 Avatar
                        if let imageURL = URL(string: profile?.profileImageURL ?? "") {
                            AsyncImage(url: imageURL) { phase in
                                switch phase {
                                case .empty:
                                    ProgressView()
                                        .frame(width: 100, height: 100)
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 100, height: 100)
                                        .clipShape(Circle())
                                case .failure:
                                    Image(systemName: "person.fill")
                                        .resizable()
                                        .foregroundColor(.gray)
                                        .frame(width: 100, height: 100)
                                @unknown default:
                                    EmptyView()
                                }
                            }
                            .padding(.top, 60)
                        } else {
                            Image(systemName: "person.fill")
                                .resizable()
                                .foregroundColor(.gray)
                                .frame(width: 100, height: 100)
                                .padding(.top, 60)
                        }


                        // 🧠 Name
                        Text(profile?.displayName ?? "Loading...")
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)

                        // 📖 Bio
                        if let bio = profile?.bio, !bio.isEmpty {
                            Text(bio)
                                .font(.callout)
                                .foregroundColor(.white)
                                .padding()
                                .frame(maxWidth: 320)
                                .background(.ultraThinMaterial)
                                .cornerRadius(25)
                        } else {
                            Text("No bio available")
                                .foregroundColor(.white.opacity(0.5))
                                .italic()
                        }
                        Button(action: {
                            showMediaPicker = true
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title)
                                Text("Add Post")
                                    .font(.title2.bold())
                            }
                            .padding()
                            .foregroundColor(.white)
                            .background(.blue)
                            .cornerRadius(12)
                        }
                        if let mediaURL = selectedMediaURL {
                            if isVideoFile(url: mediaURL) {
                                VideoPlayer(player: AVPlayer(url: mediaURL))
                                    .frame(height: 300)
                                    .cornerRadius(15)
                                    .padding(.top)
                            } else {
                                if let imageData = try? Data(contentsOf: mediaURL),
                                   let uiImage = UIImage(data: imageData) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(height: 300)
                                        .cornerRadius(15)
                                        .padding(.top)
                                } else {
                                    Text("Failed to load image")
                                        .foregroundColor(.white)
                                }
                            }
                        }




                        Spacer()
                    }
                    .padding()
                }
            }.sheet(isPresented: $showMediaPicker) {
                MediaPicker { url in
                    if let url = url {
                        print("✅ Picked media URL: \(url)")
                        selectedMediaURL = url
                        // Optional: Display preview or upload to Firebase
                    } else {
                        print("❌ No media selected")
                    }
                }
            }

            .onAppear(perform: fetchProfile)
            .sheet(isPresented: $showsettings, content: {
                Settings()
            })
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showsettings.toggle()
                    }) {
                        VStack(spacing: 2) {
                            Image(systemName: "gearshape.fill")
                                .imageScale(.large)
                            Text("settings")
                                .font(.callout)
                        }
                        .foregroundColor(.white)
                    }
                }
            }
        }
    }

    // 📥 Fetch current user's profile
    func fetchProfile() {
        guard let uid = authVM.user?.uid else { return }
        Firestore.firestore().collection("users").document(uid).getDocument { doc, error in
            if let error = error {
                print("❌ Error fetching profile: \(error.localizedDescription)")
                return
            }

            if let document = doc, document.exists {
                do {
                    self.profile = try document.data(as: AppUserProfile.self)
                } catch {
                    print("❌ Decoding error: \(error.localizedDescription)")
                }
            }
        }
    }
    func isVideoFile(url: URL) -> Bool {
        let videoTypes: [String] = ["mp4", "mov", "m4v"]
        return videoTypes.contains(url.pathExtension.lowercased())
    }

}





//madiapickerclass


struct MediaPicker: UIViewControllerRepresentable {
    var onMediaPicked: (URL?) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.selectionLimit = 1
        config.filter = .any(of: [.images, .videos])

        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        return Coordinator(onMediaPicked: onMediaPicked)
    }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onMediaPicked: (URL?) -> Void

        init(onMediaPicked: @escaping (URL?) -> Void) {
            self.onMediaPicked = onMediaPicked
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)

            guard let itemProvider = results.first?.itemProvider else {
                onMediaPicked(nil)
                return
            }

            if itemProvider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                itemProvider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _ in
                    self.onMediaPicked(url)
                }
            } else if itemProvider.hasItemConformingToTypeIdentifier(UTType.movie.identifier) {
                itemProvider.loadFileRepresentation(forTypeIdentifier: UTType.movie.identifier) { url, _ in
                    self.onMediaPicked(url)
                }
            }
        }
    }
}

