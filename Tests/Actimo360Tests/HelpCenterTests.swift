#if canImport(UIKit)
import Testing
import UIKit
@testable import Actimo360

@MainActor
private final class Listener: HelpCenterListener {
    var errors: [HelpCenterError] = []
    func onError(_ error: HelpCenterError) { errors.append(error) }
}

/// Runs as on an old iOS, so no web view is made and each screen reports one error.
@MainActor
private final class Fixture {
    let container = UIView()
    let listener = Listener()
    let helpCenter: HelpCenter

    init() throws {
        helpCenter = HelpCenter(
            config: try SdkConfig(websiteUrl: "https://shop.com", serverAddress: "https://example.com", debug: false),
            content: HelpCenterContent(tenantSlug: "company", portalId: "portal", treeId: "tree"),
            isSupported: false
        )
        helpCenter.addListener(listener)
    }

    func idle() async throws {
        try await Task.sleep(nanoseconds: 50_000_000)
    }

    func show() async throws {
        helpCenter.mount(container).render()
        try await idle()
    }
}

@MainActor
struct HelpCenterTests {
    @Test func renderShowsItInTheMountedContainer() async throws {
        let fixture = try Fixture()
        fixture.helpCenter.mount(fixture.container)
        try await fixture.idle()
        #expect(fixture.container.subviews.isEmpty)

        fixture.helpCenter.render()
        try await fixture.idle()

        #expect(fixture.container.subviews.count == 1)
        #expect(fixture.listener.errors == [.webViewOutdated])
    }

    @Test func renderBeforeMountShowsNothing() async throws {
        let fixture = try Fixture()

        fixture.helpCenter.render()
        fixture.helpCenter.mount(fixture.container)
        try await fixture.idle()

        #expect(fixture.container.subviews.isEmpty)
    }

    @Test func itCanBeShownAgainAfterUnmount() async throws {
        let fixture = try Fixture()
        try await fixture.show()

        fixture.helpCenter.unmount()
        #expect(fixture.container.subviews.isEmpty)

        try await fixture.show()
        #expect(fixture.container.subviews.count == 1)
    }

    @Test func changesMadeTogetherCauseOneReload() async throws {
        let fixture = try Fixture()
        try await fixture.show()
        fixture.listener.errors = []

        fixture.helpCenter.user(User(email: "alex@example.com")).addCategoryTags("vip").addFilterTags("billing")
        try await fixture.idle()

        #expect(fixture.listener.errors.count == 1)
    }

    @Test func changesThatChangeNothingAndNewTokensDoNotReload() async throws {
        let fixture = try Fixture()
        fixture.helpCenter.user(User(email: "alex@example.com")).addCategoryTags("vip")
        try await fixture.show()
        fixture.listener.errors = []

        fixture.helpCenter
            .user(User(email: "alex@example.com"))
            .addCategoryTags("vip")
            .removeFilterTags("missing")
            .formInitializers([:])
            .token("token")
            .refreshToken { "refresh" }
            .onRefreshToken { "new" }
        try await fixture.idle()

        #expect(fixture.listener.errors.isEmpty)
    }

    @Test func aNewUserForgetsThePlainTextToken() throws {
        let fixture = try Fixture()
        fixture.helpCenter.user(User(email: "alex@example.com")).token("alex-token")

        fixture.helpCenter.user(User(email: "sam@example.com"))

        #expect(fixture.helpCenter.tokens.token == nil)
    }

    @Test func aDestroyedHelpCenterForgetsEverythingAndIgnoresEveryCall() async throws {
        let fixture = try Fixture()
        fixture.helpCenter.user(User(email: "alex@example.com")).token("token").addCategoryTags("vip")

        fixture.helpCenter.destroy()
        fixture.helpCenter.destroy()
        try await fixture.show()

        #expect(fixture.container.subviews.isEmpty)
        #expect(fixture.helpCenter.content == HelpCenterContent(tenantSlug: "company", portalId: "portal", treeId: "tree"))
        #expect(fixture.helpCenter.tokens.token == nil)
    }

    @Test func itDoesNotKeepTheContainerOrTheListenerAlive() async throws {
        let fixture = try Fixture()
        weak var container: UIView?
        weak var listener: Listener?
        do {
            let temporaryContainer = UIView()
            let temporaryListener = Listener()
            container = temporaryContainer
            listener = temporaryListener
            fixture.helpCenter.addListener(temporaryListener).mount(temporaryContainer).render()
            try await fixture.idle()
        }

        #expect(container == nil)
        #expect(listener == nil)
    }
}
#endif
