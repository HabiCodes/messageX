//
//  logoSplash.swift
//  messageX
//
//  Created by Habishek B on 27/06/25.
//
import SwiftUI

struct SplashView: View {
    @Binding var isReady: Bool
    @State private var animate = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [.purple, .blue, .black],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
                .ignoresSafeArea()
                .blur(radius: 10)

            VStack(spacing: 30) {
                Text("Nexo")
                    .font(.system(size: 64, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.cyan, .white, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .shadow(color: .white.opacity(0.4), radius: 10)
                    .scaleEffect(animate ? 1.1 : 0.8)
                    .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: animate)

                Text("welcomes you")
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.8))
                    .opacity(animate ? 1 : 0.4)
                    .animation(.easeInOut(duration: 1), value: animate)
            }
        }
        .onAppear {
            animate = true
            // ⏳ Splash delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                isReady = true // ✅ Tell parent to go to main app
            }
        }
    }
}
