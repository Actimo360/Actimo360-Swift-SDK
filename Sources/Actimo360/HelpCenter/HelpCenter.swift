#if canImport(UIKit)
import UIKit

/// Changing the user, tags or form values reloads the page, and a half-written ticket is lost.
@MainActor
public final class HelpCenter {
    private let config: SdkConfig
    private let isSupported: Bool
    private(set) var content: HelpCenterContent
    let tokens = HelpCenterTokens()
    private var listeners: [WeakListener] = []
    // The app owns the container, and the container owns the screen. The screen keeps this object alive.
    private weak var container: UIView?
    private weak var screen: HelpCenterScreen?
    private var pendingScreen: Task<Void, Never>?
    private var isRendered = false
    private var isDestroyed = false

    init(config: SdkConfig, content: HelpCenterContent, isSupported: Bool = isWebViewSupported()) {
        self.config = config
        self.content = content
        self.isSupported = isSupported
    }

    /// `nil` means logged out. Give the new user's token after this.
    @discardableResult
    public func user(_ user: User?) -> HelpCenter {
        ifNotDestroyed {
            if content.user != nil && content.user != user { tokens.forgetPlainText() }
            var new = content
            new.user = user
            updateContent(new)
        }
    }

    @discardableResult
    public func addCategoryTags(_ tags: String...) -> HelpCenter {
        ifNotDestroyed {
            var new = content
            new.categoryTags = new.categoryTags.adding(tags)
            updateContent(new)
        }
    }

    @discardableResult
    public func removeCategoryTags(_ tags: String...) -> HelpCenter {
        ifNotDestroyed {
            var new = content
            new.categoryTags = new.categoryTags.removing(tags)
            updateContent(new)
        }
    }

    @discardableResult
    public func addFilterTags(_ tags: String...) -> HelpCenter {
        ifNotDestroyed {
            var new = content
            new.filterTags = new.filterTags.adding(tags)
            updateContent(new)
        }
    }

    @discardableResult
    public func removeFilterTags(_ tags: String...) -> HelpCenter {
        ifNotDestroyed {
            var new = content
            new.filterTags = new.filterTags.removing(tags)
            updateContent(new)
        }
    }

    /// Fills in ticket fields in advance.
    @discardableResult
    public func formInitializers(_ values: [String: JSONValue]) -> HelpCenter {
        ifNotDestroyed {
            var new = content
            new.formInitializers = values
            updateContent(new)
        }
    }

    @discardableResult
    public func token(_ token: String?) -> HelpCenter {
        ifNotDestroyed { tokens.token = token.map(TokenSource.plainText) }
    }

    /// Called each time the page loads. It has 30 seconds to answer.
    @discardableResult
    public func token(_ getToken: @escaping @MainActor () async throws -> String?) -> HelpCenter {
        ifNotDestroyed { tokens.token = .function(getToken) }
    }

    @discardableResult
    public func refreshToken(_ refreshToken: String?) -> HelpCenter {
        ifNotDestroyed { tokens.refreshToken = refreshToken.map(TokenSource.plainText) }
    }

    /// Called each time the page loads. It has 30 seconds to answer.
    @discardableResult
    public func refreshToken(_ getRefreshToken: @escaping @MainActor () async throws -> String?) -> HelpCenter {
        ifNotDestroyed { tokens.refreshToken = .function(getRefreshToken) }
    }

    /// Called when the token stops working. It has 30 seconds to answer.
    @discardableResult
    public func onRefreshToken(_ getNewToken: @escaping @MainActor () async throws -> String?) -> HelpCenter {
        ifNotDestroyed { tokens.newToken = .function(getNewToken) }
    }

    /// Chooses where to show the Help Center. It fills the whole `container`.
    @discardableResult
    public func mount(_ container: UIView) -> HelpCenter {
        ifNotDestroyed {
            if self.container !== container {
                unmount()
                self.container = container
            }
        }
    }

    /// Shows the Help Center. Call ``mount(_:)`` first.
    @discardableResult
    public func render() -> HelpCenter {
        ifNotDestroyed {
            if container == nil {
                logWarning("Nothing to show yet. Call mount() before render().")
            } else if !isRendered {
                isRendered = true
                reloadScreen()
            }
        }
    }

    /// Takes it off the screen but keeps the settings. ``mount(_:)`` and ``render()`` show it again.
    @discardableResult
    public func unmount() -> HelpCenter {
        ifNotDestroyed {
            closeScreen()
            container = nil
            isRendered = false
        }
    }

    /// Takes it off the screen and forgets everything. It cannot be used again.
    public func destroy() {
        if isDestroyed { return }
        unmount()
        listeners = []
        tokens.forgetAll()
        content = HelpCenterContent(tenantSlug: content.tenantSlug, portalId: content.portalId, treeId: content.treeId)
        isDestroyed = true
    }

    @discardableResult
    public func addListener(_ listener: any HelpCenterListener) -> HelpCenter {
        ifNotDestroyed {
            listeners.removeAll { $0.value == nil }
            if !listeners.contains(where: { $0.value === listener }) {
                listeners.append(WeakListener(value: listener))
            }
        }
    }

    @discardableResult
    public func removeListener(_ listener: any HelpCenterListener) -> HelpCenter {
        ifNotDestroyed { listeners.removeAll { $0.value === listener } }
    }

    private func ifNotDestroyed(_ action: () -> Void) -> HelpCenter {
        if isDestroyed {
            logWarning("This Help Center was destroyed. Get a new one from Actimo360.helpCenter().")
        } else {
            action()
        }
        return self
    }

    private func updateContent(_ newContent: HelpCenterContent) {
        if newContent == content { return }
        content = newContent
        reloadScreen()
    }

    private func reloadScreen() {
        closeScreen()
        // Waiting one turn makes changes made together cause one reload.
        pendingScreen = Task { @MainActor [self] in
            if !Task.isCancelled { openScreen() }
        }
    }

    private func closeScreen() {
        pendingScreen?.cancel()
        screen?.close()
        screen = nil
    }

    private func openScreen() {
        guard isRendered, let container else { return }
        let screen = HelpCenterScreen(
            config: config,
            content: content,
            tokens: tokens,
            isSupported: isSupported,
            onReady: { self.listeners.forEach { $0.value?.onReady() } },
            onError: { error in self.listeners.forEach { $0.value?.onError(error) } }
        )
        self.screen = screen
        screen.show(in: container)
    }
}

private struct WeakListener {
    weak var value: (any HelpCenterListener)?
}
#endif
