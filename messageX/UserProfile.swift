//
//  UserProfile.swift
//  messageX
//
//  Created by Habishek B on 24/06/25.
//

import Foundation
import FirebaseFirestore

struct AppUserProfile: Identifiable, Codable {
    @DocumentID var id: String?
    var displayName: String
    var bio: String
    var username: String
    var profileImageURL: String?
}
