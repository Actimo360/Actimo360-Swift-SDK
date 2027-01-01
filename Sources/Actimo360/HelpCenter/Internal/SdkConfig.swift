import Foundation

struct SdkConfig: Sendable {
    let websiteUrl: String
    let serverAddress: String
    let debug: Bool

    init(websiteUrl: String, serverAddress: String, debug: Bool) throws {
        self.websiteUrl = try originOf(websiteUrl)
        self.serverAddress = serverAddress
        self.debug = debug
    }

    func logDebug(_ message: @autoclosure () -> String) {
        if debug { logMessage(message()) }
    }

    /// Whether a frame with this origin is the small page. WebKit gives port 0 for the default port.
    func isWebsite(scheme: String, host: String, port: Int) -> Bool {
        let host = host.contains(":") && !host.hasPrefix("[") ? "[\(host)]" : host
        let origin = port == 0 ? "\(scheme)://\(host)" : "\(scheme)://\(host):\(port)"
        return (try? originOf(origin)) == websiteUrl
    }

    /// Whether this is a part of the Help Center that it cannot work without.
    func isHelpCenter(url: String) -> Bool {
        url == "\(serverAddress)/sdk/loader.js" || url.hasPrefix("\(serverAddress)/embed/")
    }
}

private func originOf(_ url: String) throws -> String {
    let components = URLComponents(string: url.trimmingCharacters(in: .whitespacesAndNewlines))
    let scheme = components?.scheme?.lowercased()
    guard let scheme, scheme == "https" || scheme == "http",
          var host = components?.host?.lowercased(), !host.isEmpty
    else {
        throw Actimo360Error(message: "websiteUrl must be a website address, such as https://shop.com")
    }

    let serverHosts = Actimo360.Environment.allCases.compactMap { URLComponents(string: $0.serverAddress)?.host }
    let bareHost = host.hasSuffix(".") ? String(host.dropLast()) : host
    if serverHosts.contains(bareHost) {
        throw Actimo360Error(message: "websiteUrl must be your own website, not an Actimo360 server")
    }

    if host.contains(":") && !host.hasPrefix("[") { host = "[\(host)]" }
    let defaultPort = scheme == "https" ? 443 : 80
    guard let port = components?.port, port != defaultPort else { return "\(scheme)://\(host)" }
    return "\(scheme)://\(host):\(port)"
}
