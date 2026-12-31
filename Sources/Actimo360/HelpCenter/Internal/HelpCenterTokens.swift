typealias TokenFunction = @MainActor () async throws -> String?

enum TokenSource {
    case plainText(String)
    case function(TokenFunction)

    @MainActor
    func read() async throws -> String? {
        switch self {
        case .plainText(let token): token
        case .function(let getToken): try await getToken()
        }
    }

    var isPlainText: Bool {
        if case .plainText = self { true } else { false }
    }
}

@MainActor
final class HelpCenterTokens {
    var token: TokenSource?
    var refreshToken: TokenSource?
    var newToken: TokenSource?

    func forgetPlainText() {
        if token?.isPlainText == true { token = nil }
        if refreshToken?.isPlainText == true { refreshToken = nil }
    }

    func forgetAll() {
        token = nil
        refreshToken = nil
        newToken = nil
    }
}
