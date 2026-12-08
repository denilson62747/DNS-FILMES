import Foundation
import Supabase

enum SupabaseBootstrap {
    private(set) static var client: SupabaseClient? = nil
    private(set) static var isConfigured: Bool = false
    private(set) static var configurationError: String? = nil

    static func configureIfAvailable() {
        if client != nil && isConfigured {
            return
        }

        let loadedValues = readConfigValues()
        guard let rawURL = loadedValues.url, let rawPublishableKey = loadedValues.key else {
            client = nil
            isConfigured = false
            configurationError = "Configure sua Publishable Key em IOS/DNSFilme/SupabaseConfig.plist (chave SUPABASE_PUBLISHABLE_KEY) ou nas variáveis do build para conectar ao projeto Supabase."
            return
        }

        let cleanURL = rawURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanKey = rawPublishableKey.trimmingCharacters(in: .whitespacesAndNewlines)

        let hasPlaceholders = cleanURL.isEmpty ||
            cleanKey.isEmpty ||
            cleanURL.contains("REPLACE_WITH") ||
            cleanKey.contains("REPLACE_WITH")

        guard !hasPlaceholders else {
            client = nil
            isConfigured = false
            configurationError = "Insira sua Supabase Publishable Key em IOS/DNSFilme/SupabaseConfig.plist (ou nas variáveis do Codemagic/Xcode) para ativar cadastro, login e avaliações."
            return
        }

        guard let parsedURL = URL(string: cleanURL),
              parsedURL.scheme?.lowercased() == "https",
              parsedURL.host?.isEmpty == false else {
            client = nil
            isConfigured = false
            configurationError = "SUPABASE_URL inválida. Utilize o endereço HTTPS oficial do projeto Supabase."
            return
        }

        if isDisallowedServiceRoleKey(cleanKey) {
            client = nil
            isConfigured = false
            configurationError = "Chave service_role / secret detectada e bloqueada por segurança. Utilize somente a Publishable Key pública no aplicativo iOS."
            return
        }

        client = SupabaseClient(
            supabaseURL: parsedURL,
            supabaseKey: cleanKey
        )
        isConfigured = true
        configurationError = nil
    }

    private static func readConfigValues() -> (url: String?, key: String?) {
        var resolvedURL: String? = nil
        var resolvedKey: String? = nil

        if let path = Bundle.main.path(forResource: "SupabaseConfig", ofType: "plist"),
           let dict = NSDictionary(contentsOfFile: path) as? [String: Any] {
            resolvedURL = (dict["SUPABASE_URL"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let plistPublishable = (dict["SUPABASE_PUBLISHABLE_KEY"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let plistAnon = (dict["SUPABASE_ANON_KEY"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            resolvedKey = [plistPublishable, plistAnon].compactMap { $0 }.first { !$0.isEmpty }
        }

        if resolvedURL == nil || resolvedURL?.isEmpty == true {
            resolvedURL = (Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if resolvedKey == nil || resolvedKey?.isEmpty == true {
            let infoPublishable = (Bundle.main.object(forInfoDictionaryKey: "SUPABASE_PUBLISHABLE_KEY") as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let infoAnon = (Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            resolvedKey = [infoPublishable, infoAnon].compactMap { $0 }.first { !$0.isEmpty }
        }

        let env = ProcessInfo.processInfo.environment
        if resolvedURL == nil || resolvedURL?.isEmpty == true {
            resolvedURL = env["SUPABASE_URL"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if resolvedKey == nil || resolvedKey?.isEmpty == true {
            let envPublishable = env["SUPABASE_PUBLISHABLE_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines)
            let envAnon = env["SUPABASE_ANON_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines)
            resolvedKey = [envPublishable, envAnon].compactMap { $0 }.first { !$0.isEmpty }
        }

        return (resolvedURL, resolvedKey)
    }

    private static func isDisallowedServiceRoleKey(_ key: String) -> Bool {
        if key.hasPrefix("sb_secret_") {
            return true
        }
        let segments = key.split(separator: ".")
        guard segments.count == 3 else { return false }

        var payload = String(segments[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = payload.count % 4
        if remainder > 0 {
            payload += String(repeating: "=", count: 4 - remainder)
        }
        guard let data = Data(base64Encoded: payload),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let role = json["role"] as? String else {
            return false
        }
        return role.lowercased() == "service_role"
    }
}
