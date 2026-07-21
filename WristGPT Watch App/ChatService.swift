import Foundation
import Security

struct ChatReply: Decodable {
    let answer: String
    let responseId: String
}

struct ErrorReply: Decodable { let error: String }

enum ChatError: LocalizedError {
    case setup, invalidServer, server(String)
    var errorDescription: String? {
        switch self {
        case .setup: "Open Settings and enter your server and token."
        case .invalidServer: "The server address is not valid."
        case .server(let message): message
        }
    }
}

enum WatchKeychain {
    private static let account = "watch-api-token"
    private static let service = "WristGPT"

    static func save(_ value: String) {
        let query = [kSecClass: kSecClassGenericPassword, kSecAttrService: service,
                     kSecAttrAccount: account] as CFDictionary
        SecItemDelete(query)
        var item = query as! [CFString: Any]
        item[kSecValueData] = Data(value.utf8)
        SecItemAdd(item as CFDictionary, nil)
    }

    static func load() -> String {
        let query = [kSecClass: kSecClassGenericPassword, kSecAttrService: service,
                     kSecAttrAccount: account, kSecReturnData: true,
                     kSecMatchLimit: kSecMatchLimitOne] as CFDictionary
        var result: AnyObject?
        guard SecItemCopyMatching(query, &result) == errSecSuccess,
              let data = result as? Data else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}

struct ChatService {
    func send(message: String, previousResponseId: String?) async throws -> ChatReply {
        let server = UserDefaults.standard.string(forKey: "serverURL") ?? ""
        let token = WatchKeychain.load()
        guard !server.isEmpty, !token.isEmpty else { throw ChatError.setup }
        guard var url = URL(string: server), url.scheme == "https" else { throw ChatError.invalidServer }
        url.append(path: "api/chat")

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        var body: [String: String] = ["message": message]
        if let previousResponseId { body["previousResponseId"] = previousResponseId }
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ChatError.server("No server response.") }
        guard (200..<300).contains(http.statusCode) else {
            let detail = (try? JSONDecoder().decode(ErrorReply.self, from: data).error) ?? "Request failed."
            throw ChatError.server(detail)
        }
        return try JSONDecoder().decode(ChatReply.self, from: data)
    }
}
