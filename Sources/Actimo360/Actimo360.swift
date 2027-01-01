/// ```
/// let helpCenter = try Actimo360(websiteUrl: "https://shop.com")
///     .helpCenter(tenantSlug: "my-company", portalId: "...", treeId: "...")
///     .user(User(email: "alex@example.com"))
///     .token { await auth.accessToken() }
///     .onRefreshToken { try await auth.refresh() }
///
/// helpCenter.mount(container).render()
/// ```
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

    #if canImport(UIKit)
    /// Creates a new ``HelpCenter``.
    ///
    /// - Parameters:
    ///   - tenantSlug: your company's short name in Actimo360.
    ///   - portalId: the id of the portal to open.
    ///   - treeId: the id of the tree that holds the topics to show.
    @MainActor
    public func helpCenter(tenantSlug: String, portalId: String, treeId: String) throws -> HelpCenter {
        let content = try HelpCenterContent.validated(tenantSlug: tenantSlug, portalId: portalId, treeId: treeId)
        return HelpCenter(config: config, content: content)
    }
    #endif
}

/// A setting given to the SDK is not usable.
public struct Actimo360Error: Error, Equatable, CustomStringConvertible, Sendable {
    public let message: String
    public var description: String { message }
}
