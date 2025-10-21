//
//  HOME.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//

import SwiftUI

struct HomeLoginView: View {
    @StateObject var authViewModel = AuthViewModel()
    @State private var showSplash = false
    @State private var goToMainApp = false

    var body: some View {
        ZStack {
            if goToMainApp {
                MainTabView() // 🚀 Your main app screen
            } else if showSplash {
                SplashView(isReady: $goToMainApp)
            } else {
                loginScreen
                    .onChange(of: authViewModel.user) {
                        if authViewModel.user != nil {
                            withAnimation {
                                showSplash = true
                            }
                        }
                    }
            }
        }
        .environmentObject(authViewModel)
    }

    var loginScreen: some View {
        ZStack {
            LinearGradient(colors: [.purple, .blue, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Text("securely send messages")
                    .font(.custom("Pacifico-Regular", size: 48))
                    .foregroundColor(.white)
                    .shadow(radius: 10)

                VStack(spacing: 20) {
                    Button(action: {}) {
                        HStack {
                            Image(systemName: "person.crop.circle.badge.plus")
                            Text("Sign Up or Continue")
                                .bold()
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white.opacity(0.2))
                        .cornerRadius(15)
                        .shadow(radius: 5)
                    }

                    Button(action: {
                        authViewModel.signInWithGoogle()
                    }) {
                        HStack {
                            Image(systemName: "globe")
                            Text("Login with Google")
                                .bold()
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.black.opacity(0.4))
                        .cornerRadius(15)
                        .shadow(radius: 5)
                    }
                }
                .padding(.horizontal, 30)
            }
        }
    }
}
