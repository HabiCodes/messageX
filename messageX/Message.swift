//
//  Message.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//

import Foundation
import FirebaseFirestore

struct Message: Identifiable, Codable {
    @DocumentID var id: String?
    var senderID: String
    var receiverID: String
    var text: String
    var timestamp: Date
    var participants: String
}
