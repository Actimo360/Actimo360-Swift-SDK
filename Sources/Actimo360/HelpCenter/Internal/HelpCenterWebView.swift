#if canImport(UIKit) && canImport(WebKit)
import UIKit
import WebKit

private let bridgeName = "Actimo360Native"

final class HelpCenterWebView: WKWebView, WKNavigationDelegate, WKUIDelegate {
    private let config: SdkConfig
    private let onReady: () -> Void
    private let onError: (HelpCenterError) -> Void
    private var bridge: PageBridge?
    private var isPageLoaded = false

    init(
        config: SdkConfig,
        content: HelpCenterContent,
        tokens: HelpCenterTokens,
        onReady: @escaping () -> Void,
        onError: @escaping (HelpCenterError) -> Void
    ) {
        self.config = config
        self.onReady = onReady
        self.onError = onError
        super.init(frame: .zero, configuration: WKWebViewConfiguration())

        if config.debug, #available(iOS 16.4, *) { isInspectable = true }
        navigationDelegate = self
        uiDelegate = self

        bridge = PageBridge(
            config: config,
            content: content,
            tokens: tokens,
            reply: { [weak self] in self?.send($0) },
            onReady: { [weak self] in self?.reportReady() },
            onLoadFailed: { [weak self] in self?.reportError(.loadFailed) }
        )
        addScripts()
        loadPage()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Not used")
    }

    func close() {
        bridge?.close()
        bridge = nil
        navigationDelegate = nil
        uiDelegate = nil
        stopLoading()
        configuration.userContentController.removeScriptMessageHandler(forName: bridgeName)
    }

    private func addScripts() {
        let controller = configuration.userContentController
        controller.add(MessageHandler(webView: self), name: bridgeName)
        // Gives the small page the same `Actimo360Native` object that it has on Android.
        controller.addUserScript(WKUserScript(
            source: """
                window.\(bridgeName) = {
                    postMessage: (message) => window.webkit.messageHandlers.\(bridgeName).postMessage(message),
                    onmessage: null,
                };
                """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        ))
        controller.addUserScript(WKUserScript(
            source: "if (location.origin === '\(config.serverAddress)') localStorage.clear();",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        ))
    }

    private func loadPage() {
        guard let file = Bundle.module.url(forResource: "actimo360_help_center", withExtension: "html"),
              let page = try? String(contentsOf: file, encoding: .utf8)
        else {
            logWarning("The Help Center page is missing from the SDK")
            return reportError(.loadFailed)
        }
        config.logDebug("Opening \(config.serverAddress) from \(config.websiteUrl)")
        loadHTMLString(page, baseURL: URL(string: config.websiteUrl))
    }

    fileprivate func receive(_ message: WKScriptMessage) {
        // Only the small page may talk to the SDK, not the frame inside it.
        let origin = message.frameInfo.securityOrigin
        guard message.frameInfo.isMainFrame,
              config.isWebsite(scheme: origin.protocol, host: origin.host, port: origin.port),
              let text = message.body as? String
        else { return }
        bridge?.receive(text)
    }

    private func send(_ message: String) {
        callAsyncJavaScript(
            "window.\(bridgeName).onmessage({ data })",
            arguments: ["data": message],
            in: nil,
            in: .page,
            completionHandler: nil
        )
    }

    private func reportReady() {
        config.logDebug("The Help Center is ready")
        onReady()
    }

    private func reportError(_ error: HelpCenterError) {
        // Reported later, so that the web view is not closed while it is still calling us.
        Task { @MainActor [weak self] in
            guard let self, bridge != nil else { return }
            onError(error)
        }
    }

    // MARK: - WKNavigationDelegate

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction
    ) async -> WKNavigationActionPolicy {
        let target: NavigationTarget = switch navigationAction.targetFrame?.isMainFrame {
        case true?: .mainFrame
        case false?: .subframe
        case nil: .newWindow
        }
        let isPageLoad = target == .mainFrame && !isPageLoaded
        if isPageLoad { isPageLoaded = true }

        guard let url = navigationAction.request.url,
              opensInAnotherApp(scheme: url.scheme, target: target, isPageLoad: isPageLoad)
        else { return .allow }
        openInAnotherApp(url)
        return .cancel
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse
    ) async -> WKNavigationResponsePolicy {
        if let response = navigationResponse.response as? HTTPURLResponse, response.statusCode >= 400,
           let url = response.url?.absoluteString, config.isHelpCenter(url: url) {
            config.logDebug("Could not load \(url): HTTP \(response.statusCode)")
            reportError(.loadFailed)
        }
        return .allow
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        reportError(.pageCrashed)
    }

    private func openInAnotherApp(_ link: URL) {
        UIApplication.shared.open(link, options: [:]) { opened in
            if !opened { logWarning("No app can open \(link.scheme ?? "this") link") }
        }
    }
}

/// WebKit keeps its message handlers alive, so this one must not keep the web view alive.
private final class MessageHandler: NSObject, WKScriptMessageHandler {
    private weak var webView: HelpCenterWebView?

    init(webView: HelpCenterWebView) {
        self.webView = webView
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        webView?.receive(message)
    }
}
#endif
