//
//  CallView.swift
//  messageX
//
//  Created by Habishek B on 29/06/25.
//

//  CallView.swift
//  messageX

import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import AVFoundation
import Combine

struct CallView: View {
    let callID: String
    let isCaller: Bool
    let otherUserID: String

    @StateObject private var rtcManager: WebRTCManager
    @Environment(\.dismiss) var dismiss

    @State private var isCallAccepted = false
    @State private var callStartTime: Date?
    @State private var timer: Timer?
    @State private var durationString: String = ""
    @State private var autoEndTimer: Timer?
    @State private var hasCleanedUp = false
    @State private var callStatus: String = ""

    init(callID: String, isCaller: Bool, otherUserID: String) {
        self.callID = callID
        self.isCaller = isCaller
        self.otherUserID = otherUserID
        _rtcManager = StateObject(wrappedValue: WebRTCManager(callID: callID, isCaller: isCaller))
    }

    var body: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [.black, .blue.opacity(0.5), .purple.opacity(0.6)]),
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Voice Call")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)

                Text(callStatusDisplay)
                    .font(.headline)
                    .foregroundColor(.white.opacity(0.8))

                if isCallAccepted {
                    Text("Duration: \(durationString)")
                        .font(.caption)
                        .foregroundColor(.green)
                }

                Spacer()

                Button(action: endCallAndLog) {
                    HStack {
                        Image(systemName: "phone.down.fill")
                        Text("End Call")
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.red)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                    .shadow(radius: 6)
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
            .padding()
        }
        .onAppear(perform: handleOnAppear)
        .onDisappear(perform: cleanup)
    }

    private var callStatusDisplay: String {
        if !callStatus.isEmpty {
            return callStatus
        } else if isCallAccepted {
            return "Call Connected"
        } else {
            return isCaller ? "Ringing..." : "Incoming Call"
        }
    }

    private func handleOnAppear() {
        configureAudioSession()

        guard !callID.isEmpty else {
            print("❌ callID is empty")
            endCallAndLog()
            return
        }

        setupWebRTC()
        listenForCallStatus()
        startAutoEndTimer()
        observeCallStatusChange()
    }

    private func setupWebRTC() {
        if isCaller {
            rtcManager.createOffer()

            rtcManager.listenForSDP(type: "answer") { [weak rtcManager] answer in
                Task {
                    try? await rtcManager?.peerConnection?.setRemoteDescription(answer)
                    print("✅ Answer set")

                    try? await Firestore.firestore().collection("calls").document(callID).updateData([
                        "status": "Call Connected"
                    ])

                    DispatchQueue.main.async {
                        isCallAccepted = true
                        callStartTime = Date()
                        startCallTimer()
                        autoEndTimer?.invalidate()
                        RingtonePlayer.stopRinging()
                    }
                }
            }
        } else {
            rtcManager.listenForSDP(type: "offer") { [weak rtcManager] offer in
                Task {
                    try? await rtcManager?.peerConnection?.setRemoteDescription(offer)
                    print("✅ Offer set")
                    rtcManager?.createAnswer()
                }
            }
        }

        rtcManager.listenForICECandidates()
    }

    private func listenForCallStatus() {
        if isCaller {
            RingtonePlayer.startRinging()
        }

        CallService().listenForCallAcceptance(callID: callID) {
            DispatchQueue.main.async {
                isCallAccepted = true
                callStartTime = Date()
                startCallTimer()
                autoEndTimer?.invalidate()
                RingtonePlayer.stopRinging()
                callStatus = "Call Connected"
            }
        } onEnded: {
            print("📴 Remote user ended call.")
            endCallAndLog()
        }
    }

    private func observeCallStatusChange() {
        Firestore.firestore().collection("calls").document(callID)
            .addSnapshotListener { snapshot, _ in
                if let data = snapshot?.data(), let status = data["status"] as? String {
                    DispatchQueue.main.async {
                        self.callStatus = status.capitalized
                    }
                }
            }
    }

    private func startAutoEndTimer() {
        autoEndTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: false) { _ in
            if !isCallAccepted {
                print("⏳ No answer after 30s. Auto-ending call.")
                endCallAndLog()
            }
        }
    }

    private func startCallTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if let start = callStartTime {
                let seconds = Int(Date().timeIntervalSince(start))
                durationString = String(format: "%02d:%02d", seconds / 60, seconds % 60)
            }
        }
    }

    private func endCallAndLog() {
        guard !hasCleanedUp else { return }
        hasCleanedUp = true

        CallService().endCall(callID: callID)

        if let userID = Auth.auth().currentUser?.uid {
            let caller = isCaller ? userID : otherUserID
            let receiver = isCaller ? otherUserID : userID

            CallService().logCall(
                callerID: caller,
                receiverID: receiver,
                isIncoming: !isCaller,
                wasAccepted: isCallAccepted
            )
        }

        cleanup()
        dismiss()
    }

    private func cleanup() {
        RingtonePlayer.stopRinging()
        timer?.invalidate()
        autoEndTimer?.invalidate()
        timer = nil
        autoEndTimer = nil
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.allowBluetoothHFP, .defaultToSpeaker])
            try session.setActive(true)
            print("🔊 Audio session configured")
        } catch {
            print("❌ Audio session error: \(error)")
        }
    }
}

