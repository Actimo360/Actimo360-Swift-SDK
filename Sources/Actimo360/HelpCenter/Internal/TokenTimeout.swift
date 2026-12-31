import Foundation

struct TokenTimeout: Error {}

/// Reads a token, but stops waiting after `timeout` seconds. A task group cannot do this: it also waits
/// for an app function that ignores cancellation, such as one built on a callback that never comes.
@MainActor
func read(_ source: TokenSource, timeout: TimeInterval) async throws -> String? {
    let race = Race()
    let work = Task { @MainActor in
        do {
            race.finish(.success(try await source.read()))
        } catch {
            race.finish(.failure(error))
        }
    }
    let timer = Task { @MainActor in
        try await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
        race.finish(.failure(TokenTimeout()))
    }
    defer {
        work.cancel()
        timer.cancel()
    }
    return try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { race.continuation = $0 }
    } onCancel: {
        Task { @MainActor in race.finish(.failure(CancellationError())) }
    }
}

@MainActor
private final class Race {
    var continuation: CheckedContinuation<String?, any Error>?

    func finish(_ result: Result<String?, any Error>) {
        continuation?.resume(with: result)
        continuation = nil
    }
}
