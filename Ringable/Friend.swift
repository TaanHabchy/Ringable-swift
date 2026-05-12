import Foundation

struct Friend: Identifiable, Codable, Equatable {
    let id: UUID
    let friendshipID: UUID
    var name: String
    var phoneNumber: String
    var isAvailable: Bool

    init(id: UUID, friendshipID: UUID, name: String, phoneNumber: String, isAvailable: Bool = true) {
        self.id = id
        self.friendshipID = friendshipID
        self.name = name
        self.phoneNumber = phoneNumber
        self.isAvailable = isAvailable
    }

    var initials: String {
        let pieces = name
            .split(separator: " ")
            .prefix(2)
            .compactMap(\.first)

        if pieces.isEmpty {
            return "#"
        }

        return pieces.map(String.init).joined().uppercased()
    }
}
