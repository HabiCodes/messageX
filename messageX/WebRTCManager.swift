//
//  WebRTCManager.swift
//  messageX
//
//  Created by Habishek B on 29/06/25.
//
//

import Foundation
import WebRTC
import FirebaseFirestore

class WebRTCManager: NSObject, ObservableObject {
    let callID: String
    let isCaller: Bool
    var peerConnection: RTCPeerConnection?
    private var db = Firestore.firestore()

    private let factory: RTCPeerConnectionFactory = {
        RTCInitializeSSL()
        return RTCPeerConnectionFactory()
    }()

    init(callID: String, isCaller: Bool) {
        self.callID = callID
        self.isCaller = isCaller
        super.init()
        setupPeerConnection()
    }

    // MARK: - Peer Setup
    private func setupPeerConnection() {
        let config = RTCConfiguration()
        config.iceServers = [
            RTCIceServer(urlStrings: ["stun:stun.l.google.com:19302"])
        ]
        config.sdpSemantics = .unifiedPlan

        let constraints = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)
        peerConnection = factory.peerConnection(with: config, constraints: constraints, delegate: self)

        // Add audio track
        let streamId = "stream"
        let audioTrack = factory.audioTrack(withTrackId: "audio0")
        peerConnection?.add(audioTrack, streamIds: [streamId])
    }

    // MARK: - Offer / Answer
    func createOffer() {
        let constraints = RTCMediaConstraints(mandatoryConstraints: ["OfferToReceiveAudio": "true"], optionalConstraints: nil)

        peerConnection?.offer(for: constraints) { [weak self] sdp, error in
            guard let self = self, let sdp = sdp else {
                print("❌ Offer creation failed: \(error?.localizedDescription ?? "Unknown")")
                return
            }

            Task {
                try? await self.peerConnection?.setLocalDescription(sdp)
                print("✅ Local offer set.")
                self.sendSDP(sdp: sdp, type: "offer")
            }
        }
    }

    func createAnswer() {
        let constraints = RTCMediaConstraints(mandatoryConstraints: ["OfferToReceiveAudio": "true"], optionalConstraints: nil)

        peerConnection?.answer(for: constraints) { [weak self] sdp, error in
            guard let self = self, let sdp = sdp else {
                print("❌ Answer creation failed: \(error?.localizedDescription ?? "Unknown")")
                return
            }

            Task {
                do {
                    try await self.peerConnection?.setLocalDescription(sdp)
                    print("✅ Local answer set.")
                    self.sendSDP(sdp: sdp, type: "answer")

                    // 🔧 Fix: Await Firestore update safely
                    try await self.db.collection("calls").document(self.callID).updateData([
                        "isAccepted": true
                    ])
                    print("✅ Firestore: isAccepted = true")
                } catch {
                    print("❌ Error in answer setup: \(error.localizedDescription)")
                }
            }
        }
    }


    // MARK: - SDP Signaling
    func sendSDP(sdp: RTCSessionDescription, type: String) {
        let data: [String: Any] = [
            "sdp": sdp.sdp,
            "type": type
        ]
        db.collection("calls").document(callID).collection("signals").document(type).setData(data)
        print("📤 SDP sent: \(type)")
    }

    func listenForSDP(type: String, completion: @escaping (RTCSessionDescription) -> Void) {
        let docRef = db.collection("calls").document(callID).collection("signals").document(type)

        // Check if the document already exists (SDP sent before listener attached)
        docRef.getDocument { snapshot, error in
            if let data = snapshot?.data(),
               let sdp = data["sdp"] as? String,
               let type = data["type"] as? String,
               let sdpType = self.getSDPType(from: type) {
                print("📥 [Initial] SDP received: \(type)")
                completion(RTCSessionDescription(type: sdpType, sdp: sdp))
            }
        }

        // Listen for real-time updates
        docRef.addSnapshotListener { snapshot, error in
            guard let data = snapshot?.data(),
                  let sdp = data["sdp"] as? String,
                  let type = data["type"] as? String,
                  let sdpType = self.getSDPType(from: type) else { return }

            print("📥 [Live] SDP received: \(type)")
            completion(RTCSessionDescription(type: sdpType, sdp: sdp))
        }
    }

    private func getSDPType(from type: String) -> RTCSdpType? {
        switch type.lowercased() {
        case "offer": return .offer
        case "answer": return .answer
        default: return nil
        }
    }

    // MARK: - ICE
    func sendICECandidate(_ candidate: RTCIceCandidate) {
        let candidateData: [String: Any] = [
            "candidate": candidate.sdp,
            "sdpMLineIndex": candidate.sdpMLineIndex,
            "sdpMid": candidate.sdpMid ?? ""
        ]

        let collection = db.collection("calls")
            .document(callID)
            .collection(isCaller ? "callerCandidates" : "calleeCandidates")

        collection.addDocument(data: candidateData)
        print("📤 ICE candidate sent")
    }

    func listenForICECandidates() {
        let collectionName = isCaller ? "calleeCandidates" : "callerCandidates"

        db.collection("calls").document(callID)
            .collection(collectionName)
            .addSnapshotListener { snapshot, error in
                snapshot?.documentChanges.forEach { change in
                    if change.type == .added {
                        let data = change.document.data()
                        if let sdp = data["candidate"] as? String,
                           let sdpMLineIndex = data["sdpMLineIndex"] as? Int32,
                           let sdpMid = data["sdpMid"] as? String {
                            let candidate = RTCIceCandidate(sdp: sdp, sdpMLineIndex: sdpMLineIndex, sdpMid: sdpMid)
                            self.peerConnection?.add(candidate)
                            print("✅ ICE candidate received and added")
                        }
                    }
                }
            }
    }
}

// MARK: - RTCPeerConnectionDelegate
extension WebRTCManager: RTCPeerConnectionDelegate {
    func peerConnection(_ peerConnection: RTCPeerConnection, didGenerate candidate: RTCIceCandidate) {
        sendICECandidate(candidate)
    }

    func peerConnection(_ peerConnection: RTCPeerConnection, didAdd stream: RTCMediaStream) {
        print("🎙️ Remote stream added")
    }

    func peerConnectionShouldNegotiate(_ peerConnection: RTCPeerConnection) {
        print("🔄 Negotiation needed")
    }

    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceConnectionState) {
        print("❄️ ICE state: \(newState.rawValue)")
    }

    // Optional stubs (for later if needed)
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange stateChanged: RTCSignalingState) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove candidates: [RTCIceCandidate]) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove stream: RTCMediaStream) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didOpen dataChannel: RTCDataChannel) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove receivers: [RTCRtpReceiver]) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceGatheringState) {}
}
