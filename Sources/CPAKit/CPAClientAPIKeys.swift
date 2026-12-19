import Foundation
import Security

/// Generates a cryptographically random API key suitable for CLIProxyAPI's `api-keys` list.
/// Format: `<prefix>` + URL-safe base64 of `byteCount` random bytes (e.g. `sk-cpa-…`).
public func generateAPIKey(prefix: String = "sk-cpa-", byteCount: Int = 24) -> String {
    var bytes = [UInt8](repeating: 0, count: max(16, byteCount))
    let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
    let data = status == errSecSuccess ? Data(bytes) : Data(UUID().uuidString.utf8)
    let token = data.base64EncodedString()
        .replacingOccurrences(of: "+", with: "-")
        .replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: "=", with: "")
    return prefix + token
}

public extension CPAClient {
    private static let apiKeysPath = "/v8/management/config/access/api-keys"

    func fetchAPIKeys() async throws -> [String] {
        try await apiKeyList().keys
    }

    func addAPIKey(_ key: String) async throws {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CPAAPIError.decoding("API 密钥不能为空") }
        try await setAPIKey(trimmed, present: true)
    }

    func deleteAPIKey(_ key: String) async throws {
        try await setAPIKey(key, present: false)
    }

    private func apiKeyList() async throws -> (keys: [String], etag: String?) {
        do {
            let (data, response) = try await dataRequest(path: Self.apiKeysPath)
            let keys = try JSONDecoder().decode([String]?.self, from: data) ?? []
            return (keys, response.value(forHTTPHeaderField: "ETag"))
        } catch CPAAPIError.httpStatus(404, _) {
            // An omitted key list has no ETag. Read the parent document to create it safely.
            struct Config: Decodable {
                struct Access: Decodable {
                    let keys: [String]?
                    enum CodingKeys: String, CodingKey { case keys = "api-keys" }
                }
                let access: Access?
            }
            let (data, response) = try await dataRequest(path: "/v8/management/config")
            let keys = try JSONDecoder().decode(Config.self, from: data).access?.keys ?? []
            return (keys, response.value(forHTTPHeaderField: "ETag"))
        }
    }

    private func setAPIKey(_ key: String, present: Bool) async throws {
        let (keys, etag) = try await apiKeyList()
        guard keys.contains(key) != present else { return }
        // Early v8 releases have no conditional writes. Keep their atomic single-key operations.
        guard let etag, !etag.isEmpty else {
            if present { try await appendLegacyAPIKey(key) }
            else { try await removeLegacyAPIKey(key) }
            return
        }
        let updated = present ? keys + [key] : keys.filter { $0 != key }
        _ = try await dataRequest(
            path: Self.apiKeysPath, method: "PUT", body: try JSONEncoder().encode(updated), ifMatch: etag
        )
    }

    private func appendLegacyAPIKey(_ trimmed: String) async throws {
        let body = try JSONSerialization.data(withJSONObject: ["old": trimmed, "new": trimmed])
        _ = try await dataRequest(path: "/v0/management/api-keys", method: "PATCH", body: body)
    }

    private func removeLegacyAPIKey(_ key: String) async throws {
        _ = try await dataRequest(
            path: "/v0/management/api-keys",
            method: "DELETE",
            queryItems: [URLQueryItem(name: "value", value: key)]
        )
    }
}
