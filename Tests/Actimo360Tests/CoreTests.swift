import Foundation
import Testing
@testable import Actimo360

private func websiteUrl(from url: String) throws -> String {
    try SdkConfig(websiteUrl: url, serverAddress: "https://example.com", debug: false).websiteUrl
}

struct SdkConfigTests {
    @Test func onlyTheWebsitePartOfTheUrlIsKept() throws {
        #expect(try websiteUrl(from: "https://shop.com") == "https://shop.com")
        #expect(try websiteUrl(from: " HTTPS://Shop.com/support?page=1 ") == "https://shop.com")
        #expect(try websiteUrl(from: "https://shop.com:443") == "https://shop.com")
        #expect(try websiteUrl(from: "http://localhost:5173/") == "http://localhost:5173")
    }

    @Test(arguments: ["", "shop.com", "https://", "file:///page.html", "ftp://shop.com"])
    func anAddressThatIsNotAWebsiteIsRefused(url: String) {
        #expect(throws: Actimo360Error(message: "websiteUrl must be a website address, such as https://shop.com")) {
            try websiteUrl(from: url)
        }
    }

    @Test(arguments: [
        "https://dash.actimo360.com", "https://d-dash.actbee.xyz",
        "http://DASH.actimo360.com:8080/page", "https://d-dash.actbee.xyz./",
    ])
    func theActimo360ServersAreRefused(url: String) {
        #expect(throws: Actimo360Error(message: "websiteUrl must be your own website, not an Actimo360 server")) {
            try websiteUrl(from: url)
        }
    }

    @Test func onlyTheWebsiteItselfMayTalkToTheSdk() throws {
        let config = try SdkConfig(websiteUrl: "https://shop.com", serverAddress: "https://example.com", debug: false)

        #expect(config.isWebsite(scheme: "https", host: "shop.com", port: 0))
        #expect(!config.isWebsite(scheme: "http", host: "shop.com", port: 0))
        #expect(!config.isWebsite(scheme: "https", host: "example.com", port: 0))
        #expect(!config.isWebsite(scheme: "https", host: "shop.com", port: 8443))
    }

    @Test func onlyTheLoaderAndTheHelpCenterAreRequired() throws {
        let config = try SdkConfig(websiteUrl: "https://shop.com", serverAddress: "https://example.com", debug: false)

        #expect(config.isHelpCenter(url: "https://example.com/sdk/loader.js"))
        #expect(config.isHelpCenter(url: "https://example.com/embed/a/b/c"))
        #expect(!config.isHelpCenter(url: "https://example.com/missing-image"))
    }
}

struct ContentTests {
    @Test func blankIdsAreRefused() {
        #expect(throws: Actimo360Error(message: "tenantSlug must not be blank")) {
            try HelpCenterContent.validated(tenantSlug: "", portalId: "portal", treeId: "tree")
        }
        #expect(throws: Actimo360Error(message: "portalId must not be blank")) {
            try HelpCenterContent.validated(tenantSlug: "company", portalId: " ", treeId: "tree")
        }
        #expect(throws: Actimo360Error(message: "treeId must not be blank")) {
            try HelpCenterContent.validated(tenantSlug: "company", portalId: "portal", treeId: "")
        }
    }

    @Test func tagsKeepTheirOrderAndAreNotRepeated() {
        #expect(["a"].adding(["b", "a", "b"]) == ["a", "b"])
        #expect(["a", "b"].removing(["a", "missing"]) == ["b"])
    }
}

struct NavigationPolicyTests {
    @Test func onlyThePageItselfAndTheFrameStayInTheWebView() {
        #expect(!opensInAnotherApp(scheme: "https", target: .mainFrame, isPageLoad: true))
        #expect(opensInAnotherApp(scheme: "https", target: .mainFrame, isPageLoad: false))
        #expect(opensInAnotherApp(scheme: "https", target: .newWindow, isPageLoad: false))
        #expect(!opensInAnotherApp(scheme: "https", target: .subframe, isPageLoad: false))
        for scheme in ["tel", "mailto", "whatsapp"] {
            #expect(opensInAnotherApp(scheme: scheme, target: .subframe, isPageLoad: false))
        }
    }
}
