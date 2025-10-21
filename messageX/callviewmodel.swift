//
//  callviewmodel.swift
//  messageX
//
//  Created by Habishek B on 04/07/25.
//

import Foundation

import Foundation
import FirebaseAuth

class CallViewModel: ObservableObject {
    @Published var isCallConnected = false
    @Published var isCallEnded = false

    private let callService = CallService()
    private var callID: String = ""
    private let callerID = Auth.auth().currentUser?.uid ?? "unknown"
    private var receiverID: String = ""

    func startCall(to receiverID: String, completion: @escaping (String?) -> Void) {
        self.receiverID = receiverID

        callService.createCallSession(callerID: callerID, receiverID: receiverID) { [weak self] callID in
            guard let self = self, let callID = callID else {
                print("❌ Call session creation failed")
                completion(nil)
                return
            }

            self.callID = callID
            completion(callID)

            self.callService.listenForCallAcceptance(callID: callID) {
                DispatchQueue.main.async {
                    self.isCallConnected = true
                }
            } onEnded: {
                DispatchQueue.main.async {
                    self.isCallConnected = false
                    self.isCallEnded = true
                }
            }
        }
    }

    func acceptCall(callID: String) {
        self.callID = callID
        callService.acceptCall(callID: callID)
    }

    func endCall() {
        guard !callID.isEmpty else { return }

        callService.endCall(callID: callID)
        callService.logCall(
            callerID: callerID,
            receiverID: receiverID,
            isIncoming: false,
            wasAccepted: isCallConnected
        )
    }
}
