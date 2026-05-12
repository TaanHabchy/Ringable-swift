import Foundation

struct LocalAccount: Equatable {
    let id: UUID
    var name: String
    var phone: String
}

@MainActor
final class FriendsStore: ObservableObject {
    @Published private(set) var account: LocalAccount?
    @Published private(set) var isUserAvailable = true
    @Published private(set) var friends: [Friend] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let client = SupabaseClient()

    private static let accountIDKey = "ringable.account.id"
    private static let accountNameKey = "ringable.account.name"
    private static let accountPhoneKey = "ringable.account.phone"

    init() {
        account = Self.loadAccount()

        if account != nil {
            Task {
                await refresh()
            }
        }
    }

    func createAccount(name: String, phone: String) async {
        let cleanedPhone = Self.cleanPhone(phone)
        let displayName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanedPhone.isEmpty else {
            errorMessage = "Enter a phone number to create your account."
            return
        }

        await run {
            let profile: SupabaseProfile

            if let existingProfile = try await client.fetchProfile(phone: cleanedPhone) {
                profile = existingProfile
            } else {
                profile = try await client.createProfile(
                    id: UUID(),
                    name: displayName.isEmpty ? cleanedPhone : displayName,
                    phone: cleanedPhone
                )
            }

            let resolvedAccount = LocalAccount(
                id: profile.id,
                name: profile.name ?? displayName,
                phone: profile.phone ?? cleanedPhone
            )

            account = resolvedAccount
            isUserAvailable = profile.isAvailable
            Self.saveAccount(resolvedAccount)
            try await loadFriends(for: resolvedAccount.id)
        }
    }

    func refresh() async {
        guard let account else {
            return
        }

        await run {
            if let profile = try await client.fetchProfile(id: account.id) {
                isUserAvailable = profile.isAvailable
            }

            try await loadFriends(for: account.id)
        }
    }

    func addFriend(name: String, phoneNumber: String) async {
        guard let account else {
            return
        }

        let cleanedPhone = Self.cleanPhone(phoneNumber)
        guard !cleanedPhone.isEmpty else {
            errorMessage = "Enter a phone number for your friend."
            return
        }

        await run {
            guard let friendProfile = try await client.fetchProfile(phone: cleanedPhone) else {
                throw RingableError.message("No Ringable profile exists for that phone number yet.")
            }

            guard friendProfile.id != account.id else {
                throw RingableError.message("That is your own phone number.")
            }

            let existingFriendships = try await client.fetchFriendships(for: account.id)
            let alreadyFriends = existingFriendships.contains { friendship in
                friendship.connects(account.id, friendProfile.id)
            }

            if !alreadyFriends {
                _ = try await client.createFriendship(from: account.id, to: friendProfile.id)
            }

            try await loadFriends(for: account.id)
        }
    }

    func removeFriend(at offsets: IndexSet) {
        let friendshipsToDelete = offsets.map { friends[$0].friendshipID }
        friends.remove(atOffsets: offsets)

        Task {
            await run {
                for friendshipID in friendshipsToDelete {
                    try await client.deleteFriendship(id: friendshipID)
                }

                if let account {
                    try await loadFriends(for: account.id)
                }
            }
        }
    }

    func setUserAvailability(_ isAvailable: Bool) async {
        guard let account else {
            return
        }

        isUserAvailable = isAvailable

        await run {
            let profile = try await client.updateAvailability(profileID: account.id, isAvailable: isAvailable)
            isUserAvailable = profile.isAvailable
        }
    }

    func signOut() {
        Self.clearAccount()
        account = nil
        friends = []
        isUserAvailable = true
        errorMessage = nil
    }

    private func loadFriends(for accountID: UUID) async throws {
        let friendships = try await client.fetchFriendships(for: accountID)
        let friendIDs = friendships.compactMap { $0.otherProfileID(for: accountID) }

        guard !friendIDs.isEmpty else {
            friends = []
            return
        }

        let profiles = try await client.fetchProfiles(ids: friendIDs)
        let profileByID = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })

        friends = friendships.compactMap { friendship in
            guard
                let profileID = friendship.otherProfileID(for: accountID),
                let profile = profileByID[profileID]
            else {
                return nil
            }

            return Friend(
                id: profile.id,
                friendshipID: friendship.id,
                name: profile.name ?? "Ringable Friend",
                phoneNumber: profile.phone ?? "",
                isAvailable: profile.isAvailable
            )
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func run(_ operation: () async throws -> Void) async {
        guard SupabaseConfig.isConfigured else {
            errorMessage = "Add your Supabase URL and anon key in SupabaseConfig.swift."
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            try await operation()
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    private static func cleanPhone(_ phone: String) -> String {
        phone.filter { $0.isNumber || $0 == "+" }
    }

    private static func loadAccount() -> LocalAccount? {
        guard
            let idString = UserDefaults.standard.string(forKey: accountIDKey),
            let id = UUID(uuidString: idString),
            let phone = UserDefaults.standard.string(forKey: accountPhoneKey)
        else {
            return nil
        }

        return LocalAccount(
            id: id,
            name: UserDefaults.standard.string(forKey: accountNameKey) ?? phone,
            phone: phone
        )
    }

    private static func saveAccount(_ account: LocalAccount) {
        UserDefaults.standard.set(account.id.uuidString, forKey: accountIDKey)
        UserDefaults.standard.set(account.name, forKey: accountNameKey)
        UserDefaults.standard.set(account.phone, forKey: accountPhoneKey)
    }

    private static func clearAccount() {
        UserDefaults.standard.removeObject(forKey: accountIDKey)
        UserDefaults.standard.removeObject(forKey: accountNameKey)
        UserDefaults.standard.removeObject(forKey: accountPhoneKey)
    }
}
