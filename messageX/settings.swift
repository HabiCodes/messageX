//
//  settings.swift
//  messageX
//
//  Created by Habishek B on 27/06/25.
//

import Foundation
import SwiftUI

struct Settings: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var showEditProfile: Bool = false

    var body: some View {
        ZStack {
            
            LinearGradient(
                gradient: Gradient(colors: [Color.black, Color.blue, Color.black, Color.blue]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 30) {
                Text("Settings")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)

                Spacer()

                // 🧊 Glass Card
                ZStack {
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 340, height: 320)
                        .cornerRadius(40)
                        .shadow(radius: 20)

                    VStack(spacing: 40) {
                        Button(action: {
                            showEditProfile.toggle()
                        }) {
                            HStack {
                                Image(systemName: "person.crop.circle.badge.pencil")
                                Text("Edit Profile")
                                    .font(.title2.bold())
                            }
                            .padding()
                            .frame(width: 250)
                            .background(Color.blue.opacity(0.8))
                            .foregroundColor(.white)
                            .cornerRadius(20)
                        }

                        // 🚪 Sign Out Button
                        Button(action: {
                            authVM.signOut()
                        }) {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("Sign Out")
                                    .font(.title2.bold())
                            }
                            .padding()
                            .frame(width: 250)
                            .background(Color.red.opacity(0.85))
                            .foregroundColor(.white)
                            .cornerRadius(20)
                        }
                    }
                }

                Spacer()
            }
            .padding()
        }
        // 💬 Edit Profile Sheet
        .sheet(isPresented: $showEditProfile) {
            ProfileSetupView()
                .environmentObject(authVM)
        }
    }
}

#Preview {
    Settings()
}
