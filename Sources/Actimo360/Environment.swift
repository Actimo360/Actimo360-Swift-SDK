extension Actimo360 {
    // Nested, so that it does not clash with SwiftUI's `@Environment`.
    /// The Actimo360 server to use.
    public enum Environment: CaseIterable, Sendable {
        case prod
        case dev

        var serverAddress: String {
            switch self {
            case .prod: "https://dash.actimo360.com"
            case .dev: "https://d-dash.actbee.xyz"
            }
        }
    }
}
