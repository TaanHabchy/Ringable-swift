import Foundation

struct SupabaseProfile: Codable, Identifiable, Equatable {
    let id: UUID
    let isAvailable: Bool
    let name: String?
    let phone: String?

    enum CodingKeys: String, CodingKey {
        case id
        case isAvailable = "is_available"
        case name
        case phone
    }
}

struct SupabaseFriendship: Codable, Identifiable, Equatable {
    let id: UUID
    let friendAID: UUID?
    let friendBID: UUID?

    enum CodingKeys: String, CodingKey {
        case id
        case friendAID = "friend_a_id"
        case friendBID = "friend_b_id"
    }

    func connects(_ firstProfileID: UUID, _ secondProfileID: UUID) -> Bool {
        (friendAID == firstProfileID && friendBID == secondProfileID) ||
        (friendAID == secondProfileID && friendBID == firstProfileID)
    }

    func otherProfileID(for profileID: UUID) -> UUID? {
        if friendAID == profileID {
            return friendBID
        }

        if friendBID == profileID {
            return friendAID
        }

        return nil
    }
}

enum RingableError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let message):
            return message
        }
    }
}
