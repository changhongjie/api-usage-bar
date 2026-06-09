import Foundation

enum HTTPResponseValidator {
    static func validate(response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ProviderError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? "Unknown provider error"
            throw ProviderError.requestFailed(httpResponse.statusCode, body)
        }
    }
}
