//
//  messageXApp.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//



import SwiftUI
import Firebase

@main
struct messageXApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject var authVM = AuthViewModel()
    @State private var isSplashDone = false

    var body: some Scene {
        WindowGroup {
            if isSplashDone {
                ContentView()
                    .environmentObject(authVM)
            } else {
                SplashView(isReady: $isSplashDone)
                    .environmentObject(authVM)
            }
        }
    }
}





//messageXApp
