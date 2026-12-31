#if canImport(UIKit)
import UIKit

/// Holds the web view, or the message shown in its place.
final class HelpCenterScreen: UIView {
    private let config: SdkConfig
    private let content: HelpCenterContent
    private let tokens: HelpCenterTokens
    private let isSupported: Bool
    private let onReady: () -> Void
    private let onError: (HelpCenterError) -> Void
    private var webView: HelpCenterWebView?

    init(
        config: SdkConfig,
        content: HelpCenterContent,
        tokens: HelpCenterTokens,
        isSupported: Bool,
        onReady: @escaping () -> Void,
        onError: @escaping (HelpCenterError) -> Void
    ) {
        self.config = config
        self.content = content
        self.tokens = tokens
        self.isSupported = isSupported
        self.onReady = onReady
        self.onError = onError
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Not used")
    }

    func show(in container: UIView) {
        container.addSubview(self)
        fill(container)
        loadPage()
    }

    func close() {
        closePage()
        removeFromSuperview()
    }

    private func loadPage() {
        closePage()
        guard isSupported else { return showError(.webViewOutdated) }

        let webView = HelpCenterWebView(
            config: config,
            content: content,
            tokens: tokens,
            onReady: onReady,
            onError: { [weak self] in self?.showError($0) }
        )
        self.webView = webView
        addSubview(webView)
        webView.fill(self)
    }

    private func closePage() {
        subviews.forEach { $0.removeFromSuperview() }
        webView?.close()
        webView = nil
    }

    private func showError(_ error: HelpCenterError) {
        closePage()
        // An app cannot open the iOS update screen, so an old iOS gets no button.
        let errorView = switch error {
        case .webViewOutdated:
            ErrorView(message: "actimo360_webview_outdated")
        case .loadFailed, .pageCrashed:
            ErrorView(message: "actimo360_load_failed", action: "actimo360_try_again") { [weak self] in
                self?.loadPage()
            }
        }
        addSubview(errorView)
        errorView.fill(self)
        onError(error)
    }
}

extension UIView {
    func fill(_ parent: UIView) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: parent.topAnchor),
            bottomAnchor.constraint(equalTo: parent.bottomAnchor),
            leadingAnchor.constraint(equalTo: parent.leadingAnchor),
            trailingAnchor.constraint(equalTo: parent.trailingAnchor),
        ])
    }
}
#endif
