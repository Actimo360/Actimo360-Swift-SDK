enum NavigationTarget {
    case mainFrame
    case subframe
    case newWindow
}

/// Links to other pages open outside the app, never in the Help Center's web view.
func opensInAnotherApp(scheme: String?, target: NavigationTarget, isPageLoad: Bool) -> Bool {
    switch target {
    case .newWindow: true
    case .mainFrame: !isPageLoad
    // The Help Center moves between its own pages inside its frame.
    case .subframe: !["http", "https", "about", "blob", "data"].contains(scheme?.lowercased() ?? "about")
    }
}
