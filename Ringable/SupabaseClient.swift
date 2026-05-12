import Foundation

final class SupabaseClient {
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    private let session: URLSession

    init(session: URLSession = .shared) {
        decoder = JSONDecoder()
        encoder = JSONEncoder()
        self.session = session
    }

    func fetchProfile(id: UUID) async throws -> SupabaseProfile? {
        let profiles: [SupabaseProfile] = try await request(
            table: "profiles",
            queryItems: [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "id", value: "eq.\(id.uuidString)")
            ]
        )

        return profiles.first
    }

    func fetchProfile(phone: String) async throws -> SupabaseProfile? {
        let profiles: [SupabaseProfile] = try await request(
            table: "profiles",
            queryItems: [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "phone", value: "eq.\(phone)")
            ]
        )

        return profiles.first
    }

    func fetchProfiles(ids: [UUID]) async throws -> [SupabaseProfile] {
        guard !ids.isEmpty else {
            return []
        }

        let joinedIDs = ids.map(\.uuidString).joined(separator: ",")

        return try await request(
            table: "profiles",
            queryItems: [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "id", value: "in.(\(joinedIDs))")
            ]
        )
    }

    func createProfile(id: UUID, name: String, phone: String) async throws -> SupabaseProfile {
        struct NewProfile: Encodable {
            let id: UUID
            let name: String
            let phone: String
        }

        let profiles: [SupabaseProfile] = try await request(
            table: "profiles",
            method: "POST",
            body: NewProfile(id: id, name: name, phone: phone),
            prefer: "return=representation"
        )

        guard let profile = profiles.first else {
            throw RingableError.message("Supabase did not return the created profile.")
        }

        return profile
    }

    func updateAvailability(profileID: UUID, isAvailable: Bool) async throws -> SupabaseProfile {
        struct AvailabilityUpdate: Encodable {
            let is_available: Bool
        }

        let profiles: [SupabaseProfile] = try await request(
            table: "profiles",
            method: "PATCH",
            queryItems: [
                URLQueryItem(name: "id", value: "eq.\(profileID.uuidString)")
            ],
            body: AvailabilityUpdate(is_available: isAvailable),
            prefer: "return=representation"
        )

        guard let profile = profiles.first else {
            throw RingableError.message("Supabase did not return the updated profile.")
        }

        return profile
    }

    func fetchFriendships(for profileID: UUID) async throws -> [SupabaseFriendship] {
        try await request(
            table: "friends",
            queryItems: [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(
                    name: "or",
                    value: "(friend_a_id.eq.\(profileID.uuidString),friend_b_id.eq.\(profileID.uuidString))"
                )
            ]
        )
    }

    func createFriendship(from profileID: UUID, to friendID: UUID) async throws -> SupabaseFriendship {
        struct NewFriendship: Encodable {
            let friend_a_id: UUID
            let friend_b_id: UUID
        }

        let friendships: [SupabaseFriendship] = try await request(
            table: "friends",
            method: "POST",
            body: NewFriendship(friend_a_id: profileID, friend_b_id: friendID),
            prefer: "return=representation"
        )

        guard let friendship = friendships.first else {
            throw RingableError.message("Supabase did not return the created friendship.")
        }

        return friendship
    }

    func deleteFriendship(id: UUID) async throws {
        let _: EmptyResponse = try await request(
            table: "friends",
            method: "DELETE",
            queryItems: [
                URLQueryItem(name: "id", value: "eq.\(id.uuidString)")
            ],
            prefer: "return=minimal"
        )
    }

    private func request<Response: Decodable>(
        table: String,
        method: String = "GET",
        queryItems: [URLQueryItem] = [],
        body: Encodable? = nil,
        prefer: String? = nil
    ) async throws -> Response {
        var components = URLComponents(
            url: SupabaseConfig.restURL.appendingPathComponent(table),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = queryItems.isEmpty ? nil : queryItems

        guard let url = components?.url else {
            throw RingableError.message("Could not build the Supabase request URL.")
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let prefer {
            request.setValue(prefer, forHTTPHeaderField: "Prefer")
        }

        if let body {
            request.httpBody = try encoder.encode(AnyEncodable(body))
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw RingableError.message("Supabase returned an invalid response.")
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            let message = String(data: data, encoding: .utf8) ?? "Unknown Supabase error"
            throw RingableError.message("Supabase error \(httpResponse.statusCode): \(message)")
        }

        if Response.self == EmptyResponse.self {
            return EmptyResponse() as! Response
        }

        return try decoder.decode(Response.self, from: data)
    }
}

private struct AnyEncodable: Encodable {
    private let encodeValue: (Encoder) throws -> Void

    init(_ value: Encodable) {
        encodeValue = value.encode(to:)
    }

    func encode(to encoder: Encoder) throws {
        try encodeValue(encoder)
    }
}

private struct EmptyResponse: Decodable {}
