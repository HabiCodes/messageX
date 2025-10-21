//
//  callModel.swift
//  messageX
//
//  Created by Habishek B on 29/06/25.
//

import Foundation
import FirebaseFirestore
import AVFoundation


struct CallSession: Codable, Identifiable {
    @DocumentID var id: String?
    var callerID: String
    var receiverID: String
    var isAccepted: Bool
    var isEnded: Bool
    var timestamp: Date
}


class RingtonePlayer {
    private static var player: AVAudioPlayer?

    static func startRinging() {
        guard let url = Bundle.main.url(forResource: "incoming-call-2-296474", withExtension: "mp3") else {
            print("❌ Ringtone file not found.")
            return
        }

        if let currentPlayer = player, currentPlayer.isPlaying {
            print("⚠️ Ringtone already playing.")
            return
        }

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)

            player = try AVAudioPlayer(contentsOf: url)
            player?.numberOfLoops = -1 // 🔁 Loop forever
            player?.prepareToPlay()
            player?.play()

            print("🔊 Ringtone started.")
        } catch {
            print("❌ Failed to play ringtone: \(error)")
        }
    }

    static func stopRinging() {
        player?.stop()
        player = nil

        do {
            try AVAudioSession.sharedInstance().setActive(false)
        } catch {
            print("⚠️ Failed to deactivate audio session: \(error)")
        }

        print("🔇 Ringtone stopped.")
    }
}
