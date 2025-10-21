//
//  incomingcall.swift
//  messageX
//
//  Created by Habishek B on 29/06/25.
//
import SwiftUI
import FirebaseAuth
import AVFoundation
import FirebaseFirestore

struct IncomingCallBanner: View {
    var callID: String
    var callerID: String
    var onDismiss: () -> Void

    @State private var navigateToCall = false
    @State private var isLoading = false
    @State private var isVisible = true

    var body: some View {
        VStack {
            if isVisible {
                VStack(spacing: 12) {
                    Text("⚠︎ Incoming Call")
                        .font(.headline)
                        .foregroundColor(.white)

                    Text("From: \(callerID)")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))

                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        HStack(spacing: 24) {
                            Button(action: handleAccept) {
                                Label("Accept", systemImage: "phone.fill.arrow.up.right")
                                    .frame(width: 100, height: 36)
                                    .background(Color.green)
                                    .foregroundColor(.white)
                                    .clipShape(Capsule())
                            }

                            Button(action: handleDecline) {
                                Label("Decline", systemImage: "phone.down.fill")
                                    .frame(width: 100, height: 36)
                                    .background(Color.red)
                                    .foregroundColor(.white)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                .padding()
                .background(LinearGradient(
                    gradient: Gradient(colors: [Color.black, Color.blue.opacity(0.9)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .cornerRadius(16)
                .shadow(radius: 8)
                .padding(.horizontal)
                .transition(.move(edge: .top).combined(with: .opacity))
                .onAppear {
                    validateCallStatus()
                }
                .onDisappear {
                    stopRingtone()
                }
            }

            NavigationLink(destination: CallView(callID: callID, isCaller: false, otherUserID: callerID), isActive: $navigateToCall) {
                EmptyView()
            }

            Spacer()
        }
        .animation(.easeInOut, value: isVisible)
    }

    // MARK: - Validate Active Call
    private func validateCallStatus() {
        guard !callID.isEmpty else {
            print("❌ IncomingCallBanner: callID is empty. Hiding view.")
            isVisible = false
            return
        }

        Firestore.firestore().collection("calls").document(callID).getDocument { doc, error in
            if let error = error {
                print("❌ Firestore error: \(error.localizedDescription)")
                isVisible = false
                return
            }

            guard let data = doc?.data(),
                  let isEnded = data["isEnded"] as? Bool,
                  isEnded == false else {
                print("⚠️ Call already ended or not found. Hiding banner.")
                isVisible = false
                return
            }

            print("📞 Incoming call is active.")
            startRingtone()
            listenForCallEnd()
        }
    }

    // MARK: - Accept
    private func handleAccept() {
        guard !callID.isEmpty else {
            print("❌ callID is empty")
            return
        }

        isLoading = true
        CallService().acceptCall(callID: callID)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            stopRingtone()
            isVisible = false
            navigateToCall = true
        }
    }

    // MARK: - Decline
    private func handleDecline() {
        stopRingtone()
        isVisible = false
        CallService().endCall(callID: callID, reason: "declined")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onDismiss()
        }
    }

    // MARK: - Listen for Ended Call
    private func listenForCallEnd() {
        CallService().listenForCallAcceptance(callID: callID, onAccepted: {}, onEnded: {
            print("📴 Caller ended the call before pickup.")
            stopRingtone()
            isVisible = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                onDismiss()
            }
        })
    }

    // MARK: - Ringtone
    private func startRingtone() {
        RingtonePlayer.startRinging()
    }

    private func stopRingtone() {
        RingtonePlayer.stopRinging()
    }
}
