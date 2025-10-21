//
//  ContentView.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//
import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authVM: AuthViewModel

    var body: some View {
        Group {
            if authVM.isAuthenticated {
                MainTabView()
            } else {
                MainTabView()
                //HomeLoginView()
            }
        }
        .animation(.easeInOut, value: authVM.isAuthenticated)
    }
}


#Preview {
    ContentView()
}
