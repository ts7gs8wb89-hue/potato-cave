import Foundation
import Combine
import Security

enum BulbaCloudError: LocalizedError {
    case invalidResponse
    case server(String)
    case notSignedIn
    case keychain(OSStatus)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Сервер вернул непонятный ответ."
        case .server(let message): return message
        case .notSignedIn: return "Сначала войди в аккаунт Potato Cave."
        case .keychain(let status): return "Не удалось сохранить вход (\(status))."
        }
    }
}

private struct AuthResponse: Decodable {
    let access_token: String?
    let refresh_token: String?
    let user: AuthUser
}
private struct AuthUser: Decodable { let id: String }
private struct AuthSession: Codable {
    let accessToken: String
    let refreshToken: String
    let userID: String
}
private struct BulbaCloudRow: Decodable {
    let snapshot: BulbaSnapshot
}

@MainActor
final class BulbaCloudSync: ObservableObject {
    static let shared = BulbaCloudSync()

    @Published private(set) var signedIn = false
    @Published private(set) var email = ""
    @Published private(set) var status = "Облако не подключено"

    private let baseURL = URL(string: "https://yzkwhhzbtbkmataqlxsv.supabase.co")!
    // Supabase publishable key. This key is designed for client-side use;
    // database access is still protected by authenticated RLS policies.
    private let publishableKey = "sb_publishable_UZfdAqV7gxzNmXpOpCUn5Q_a6BKmkml"
    private let keychainService = "com.potatocave.cloud-session"
    private var session: AuthSession?

    private init() {
        session = readSession()
        signedIn = session != nil
    }

    func signUp(email: String, password: String) async throws {
        let response: AuthResponse = try await authRequest(
            path: "/auth/v1/signup",
            body: ["email": email, "password": password]
        )
        guard response.access_token != nil, response.refresh_token != nil else {
            throw BulbaCloudError.server("Аккаунт создан. Подтверди адрес электронной почты, затем войди.")
        }
        save(response, email: email)
        status = "Аккаунт создан"
    }

    func signIn(email: String, password: String) async throws {
        let response: AuthResponse = try await authRequest(
            path: "/auth/v1/token?grant_type=password",
            body: ["email": email, "password": password]
        )
        guard response.access_token != nil, response.refresh_token != nil else {
            throw BulbaCloudError.server("Не удалось получить сессию. Проверь почту и пароль.")
        }
        save(response, email: email)
        status = "Вход выполнен"
    }

    func setStatus(_ value: String) { status = value }

    func signOut() {
        session = nil
        signedIn = false
        email = ""
        status = "Вы вышли из аккаунта"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService
        ]
        SecItemDelete(query as CFDictionary)
    }

    func sync(_ snapshot: BulbaSnapshot) async throws -> BulbaSnapshot {
        guard var current = session else { throw BulbaCloudError.notSignedIn }
        if let refreshed = try? await refresh(current) {
            current = refreshed
            session = refreshed
            try storeSession(refreshed)
        }

        var request = URLRequest(url: baseURL.appending(path: "/rest/v1/bulba_pets"))
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(current.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("resolution=merge-duplicates,return=minimal", forHTTPHeaderField: "Prefer")
        request.url = URL(string: baseURL.absoluteString + "/rest/v1/bulba_pets?on_conflict=user_id")
        let encoder = JSONEncoder()
        let payload = try encoder.encode(snapshot)
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "user_id": current.userID,
            "snapshot": try JSONSerialization.jsonObject(with: payload),
            "updated_at": ISO8601DateFormatter().string(from: .now)
        ])

        let (_, response) = try await URLSession.shared.data(for: request)
        try validate(response)
        status = "Бульба сохранён в облаке ☁️"
        return snapshot
    }

    func restore() async throws -> BulbaSnapshot? {
        guard var current = session else { throw BulbaCloudError.notSignedIn }
        if let refreshed = try? await refresh(current) {
            current = refreshed
            session = refreshed
            try storeSession(refreshed)
        }
        var components = URLComponents(url: baseURL.appending(path: "/rest/v1/bulba_pets"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "select", value: "snapshot"),
            URLQueryItem(name: "user_id", value: "eq.\(current.userID)")
        ]
        var request = URLRequest(url: components.url!)
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(current.accessToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response)
        let rows = try JSONDecoder().decode([BulbaCloudRow].self, from: data)
        status = rows.isEmpty ? "В облаке пока нет сохранения" : "Сохранение загружено ☁️"
        return rows.first?.snapshot
    }

    private func authRequest(path: String, body: [String: String]) async throws -> AuthResponse {
        var request = URLRequest(url: URL(string: baseURL.absoluteString + path)!)
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
        return try JSONDecoder().decode(AuthResponse.self, from: data)
    }

    private func refresh(_ old: AuthSession) async throws -> AuthSession {
        var request = URLRequest(url: URL(string: baseURL.absoluteString + "/auth/v1/token?grant_type=refresh_token")!)
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["refresh_token": old.refreshToken])
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
        let auth = try JSONDecoder().decode(AuthResponse.self, from: data)
        guard let access = auth.access_token, let refresh = auth.refresh_token else {
            throw BulbaCloudError.server("Сессия истекла. Войди в аккаунт заново.")
        }
        return AuthSession(accessToken: access, refreshToken: refresh, userID: auth.user.id)
    }

    private func save(_ response: AuthResponse, email: String) {
        guard let access = response.access_token, let refresh = response.refresh_token else { return }
        let value = AuthSession(accessToken: access, refreshToken: refresh, userID: response.user.id)
        session = value
        signedIn = true
        self.email = email
        do { try storeSession(value) }
        catch { status = error.localizedDescription }
    }

    private func storeSession(_ value: AuthSession) throws {
        let data = try JSONEncoder().encode(value)
        let identity: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService
        ]
        SecItemDelete(identity as CFDictionary)
        var query = identity
        query[kSecValueData as String] = data
        let result = SecItemAdd(query as CFDictionary, nil)
        guard result == errSecSuccess else { throw BulbaCloudError.keychain(result) }
    }

    private func readSession() -> AuthSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(AuthSession.self, from: data)
    }

    private func validate(_ response: URLResponse, data: Data? = nil) throws {
        guard let http = response as? HTTPURLResponse else { throw BulbaCloudError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
                .flatMap { ($0["msg"] as? String) ?? ($0["message"] as? String) ?? ($0["error_description"] as? String) }
            throw BulbaCloudError.server(message ?? "Ошибка облака (HTTP \(http.statusCode)).")
        }
    }
}
