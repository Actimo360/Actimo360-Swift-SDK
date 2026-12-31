import Foundation

/// Answers the messages of the small page, `actimo360_help_center.html`.
@MainActor
final class PageBridge {
    private let config: SdkConfig
    private let content: HelpCenterContent
    private let tokens: HelpCenterTokens
    private let tokenTimeout: TimeInterval
    private let reply: (String) -> Void
    private let onReady: () -> Void
    private let onLoadFailed: () -> Void
    private var questions: [UUID: Task<Void, Never>] = [:]

    init(
        config: SdkConfig,
        content: HelpCenterContent,
        tokens: HelpCenterTokens,
        tokenTimeout: TimeInterval = 30,
        reply: @escaping (String) -> Void,
        onReady: @escaping () -> Void,
        onLoadFailed: @escaping () -> Void
    ) {
        self.config = config
        self.content = content
        self.tokens = tokens
        self.tokenTimeout = tokenTimeout
        self.reply = reply
        self.onReady = onReady
        self.onLoadFailed = onLoadFailed
    }

    deinit {
        questions.values.forEach { $0.cancel() }
    }

    func receive(_ message: String) {
        guard let request = try? JSONDecoder().decode(Request.self, from: Data(message.utf8)) else { return }

        switch request.type {
        case "start":
            send(ConfigMessage(serverAddress: config.serverAddress, config: content))
        case "ask":
            if let id = request.id, let what = request.what { answer(id: id, what: what) }
        case "ready":
            onReady()
        case "error":
            onLoadFailed()
        default:
            break
        }
    }

    /// Stops the questions that are still waiting. Nothing is answered after this.
    func close() {
        questions.values.forEach { $0.cancel() }
        questions = [:]
    }

    private func answer(id: Int, what: String) {
        config.logDebug("The Help Center asked for: \(what)")
        let key = UUID()
        let tokens = tokens
        let timeout = tokenTimeout
        // The task must not keep the bridge alive while the app is getting the token.
        questions[key] = Task { @MainActor [weak self] in
            var answer = AnswerMessage(id: id)
            do {
                answer.value = try await Self.token(what, from: tokens, timeout: timeout)
            } catch is TokenTimeout {
                logWarning("The app took too long to give a token")
                answer.error = "TIMEOUT"
            } catch {
                if Task.isCancelled { return }
                logWarning("The app could not give a token: \(type(of: error))")
                answer.error = String(describing: type(of: error))
            }
            if Task.isCancelled { return }
            self?.questions[key] = nil
            self?.send(answer)
        }
    }

    private static func token(
        _ what: String,
        from tokens: HelpCenterTokens,
        timeout: TimeInterval
    ) async throws -> String? {
        let source: TokenSource?
        switch what {
        case "token": source = tokens.token
        case "refreshToken": source = tokens.refreshToken
        case "newToken": source = tokens.newToken
        default: throw UnknownToken()
        }

        var token: String?
        if let source { token = try await read(source, timeout: timeout) }
        if what == "newToken" && token == nil { throw MissingToken() }
        return token
    }

    private func send(_ message: some Encodable) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        do {
            reply(String(decoding: try encoder.encode(message), as: UTF8.self))
        } catch {
            logWarning("Could not write a message to the page: \(error)")
        }
    }

    private struct Request: Decodable {
        let type: String
        let id: Int?
        let what: String?
    }

    private struct ConfigMessage: Encodable {
        let type = "config"
        let serverAddress: String
        let config: HelpCenterContent
    }

    private struct AnswerMessage: Encodable {
        let type = "answer"
        let id: Int
        var value: String?
        var error: String?
    }

    private struct MissingToken: Error {}
    private struct UnknownToken: Error {}
}
