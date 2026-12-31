/// The entry point of the SDK.
public struct Actimo360: Sendable {
    let config: SdkConfig

    /// - Parameters:
    ///   - websiteUrl: a website that the portal allows, such as `https://shop.com`.
    ///     `localhost` works too. The Actimo360 server addresses are refused.
    ///   - environment: the Actimo360 server to connect to.
    ///   - debug: writes logs and lets Safari inspect the page. Use it only while developing.
    public init(websiteUrl: String, environment: Environment = .prod, debug: Bool = false) throws {
        self.init(config: try SdkConfig(
            websiteUrl: websiteUrl,
            serverAddress: environment.serverAddress,
            debug: debug
        ))
    }

    init(config: SdkConfig) {
        self.config = config
    }
}

/// A setting given to the SDK is not usable.
public struct Actimo360Error: Error, Equatable, CustomStringConvertible, Sendable {
    public let message: String
    public var description: String { message }
}
