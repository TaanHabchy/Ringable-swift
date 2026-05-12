import Foundation

enum SupabaseConfig {
    static let projectURL = "https://YOUR-PROJECT.supabase.co"
    static let anonKey = "YOUR_SUPABASE_ANON_KEY"

    static var isConfigured: Bool {
        !projectURL.contains("YOUR-PROJECT") && !anonKey.contains("YOUR_SUPABASE_ANON_KEY")
    }

    static var restURL: URL {
        URL(string: projectURL + "/rest/v1")!
    }
}
