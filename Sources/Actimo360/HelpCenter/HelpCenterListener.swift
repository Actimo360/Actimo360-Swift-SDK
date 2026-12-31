/// The Help Center does not keep its listeners alive: keep a reference to yours.
@MainActor
public protocol HelpCenterListener: AnyObject {
    /// Called each time the Help Center opens or reloads.
    func onReady()

    /// The customer already sees a message about the `error`.
    func onError(_ error: HelpCenterError)
}

extension HelpCenterListener {
    public func onReady() {}
    public func onError(_ error: HelpCenterError) {}
}

public enum HelpCenterError: Error, Equatable, Sendable {
    /// No internet or a wrong id. iOS cannot report a website that the portal does not allow.
    case loadFailed

    /// iOS is older than version 16.4.
    case webViewOutdated

    /// iOS stopped the page, usually because of low memory.
    case pageCrashed
}
