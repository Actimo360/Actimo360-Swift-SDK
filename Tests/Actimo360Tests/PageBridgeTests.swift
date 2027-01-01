import Foundation
import Testing
@testable import Actimo360

@MainActor
private final class Page {
    var replies: [String] = []
    var events: [String] = []
    let tokens = HelpCenterTokens()
    private(set) var bridge: PageBridge!

    init(content: HelpCenterContent = HelpCenterContent(tenantSlug: "c", portalId: "p", treeId: "t"),
         tokenTimeout: TimeInterval = 30) throws {
        bridge = PageBridge(
            config: try SdkConfig(websiteUrl: "https://shop.com", serverAddress: "https://example.com", debug: false),
            content: content,
            tokens: tokens,
            tokenTimeout: tokenTimeout,
            reply: { [unowned self] in replies.append($0) },
            onReady: { [unowned self] in events.append("ready") },
            onLoadFailed: { [unowned self] in events.append("failed") }
        )
    }

    func ask(_ what: String) async throws -> String {
        let count = replies.count
        bridge.receive(#"{"type":"ask","id":1,"what":"\#(what)"}"#)
        try await waitUntil { replies.count > count }
        return replies[count]
    }
}

struct Stuck: Error {}

@MainActor
func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<500 {
        if condition() { return }
        try await Task.sleep(nanoseconds: 10_000_000)
    }
    throw Stuck()
}

private struct Refused: Error {}

@MainActor
struct PageBridgeTests {
    @Test func thePageGetsItsSettingsWhenItStarts() throws {
        let page = try Page(content: HelpCenterContent(
            tenantSlug: "company",
            portalId: "portal",
            treeId: "tree",
            user: User(email: "alex@example.com", metadata: ["plan": "gold", "seats": 3, "none": nil]),
            categoryTags: ["vip"],
            formInitializers: ["subject": "Hello \"</script>\"", "bad": .double(.nan), "list": [true, 1.5]]
        ))

        page.bridge.receive(#"{"type":"start"}"#)

        let expected = #"{"config":{"categoryTags":["vip"],"filterTags":[],"#
            + #""formInitializers":{"bad":null,"list":[true,1.5],"subject":"Hello \"</script>\""},"#
            + #""portalId":"portal","tenantSlug":"company","treeId":"tree","#
            + #""user":{"email":"alex@example.com","metadata":{"none":null,"plan":"gold","seats":3}}},"#
            + #""serverAddress":"https://example.com","type":"config"}"#
        #expect(page.replies == [expected])
    }

    @Test func readyAndErrorArePassedOnAndOtherMessagesAreIgnored() throws {
        let page = try Page()

        for message in [#"{"type":"ready"}"#, #"{"type":"error"}"#, #"{"type":"unknown"}"#, "not JSON"] {
            page.bridge.receive(message)
        }

        #expect(page.events == ["ready", "failed"])
        #expect(page.replies.isEmpty)
    }

    @Test func eachTokenIsAnsweredFromItsOwnSource() async throws {
        let page = try Page()
        page.tokens.token = .plainText("first")
        page.tokens.refreshToken = .function { "second" }
        page.tokens.newToken = .function { "third" }

        #expect(try await page.ask("token") == #"{"id":1,"type":"answer","value":"first"}"#)
        #expect(try await page.ask("refreshToken") == #"{"id":1,"type":"answer","value":"second"}"#)
        #expect(try await page.ask("newToken") == #"{"id":1,"type":"answer","value":"third"}"#)
    }

    @Test func missingTokens() async throws {
        let page = try Page()

        #expect(try await page.ask("token") == #"{"id":1,"type":"answer"}"#)
        #expect(try await page.ask("newToken") == #"{"error":"MissingToken","id":1,"type":"answer"}"#)
        #expect(try await page.ask("password") == #"{"error":"UnknownToken","id":1,"type":"answer"}"#)
    }

    @Test func aFailingFunctionIsAnsweredWithTheKindOfErrorOnly() async throws {
        let page = try Page()
        page.tokens.token = .function { throw Refused() }

        #expect(try await page.ask("token") == #"{"error":"Refused","id":1,"type":"answer"}"#)
    }

    @Test func aFunctionThatIgnoresCancellationStillTimesOut() async throws {
        let page = try Page(tokenTimeout: 0.05)
        var forever: CheckedContinuation<String?, Never>?
        page.tokens.token = .function { await withCheckedContinuation { forever = $0 } }

        #expect(try await page.ask("token") == #"{"error":"TIMEOUT","id":1,"type":"answer"}"#)
        forever?.resume(returning: nil)
    }

    @Test func nothingIsAnsweredAfterThePageIsClosed() async throws {
        let page = try Page()
        var waiting: CheckedContinuation<String?, Never>?
        page.tokens.token = .function { await withCheckedContinuation { waiting = $0 } }
        page.bridge.receive(#"{"type":"ask","id":1,"what":"token"}"#)
        try await waitUntil { waiting != nil }

        page.bridge.close()
        waiting?.resume(returning: "late")
        try await Task.sleep(nanoseconds: 50_000_000)

        #expect(page.replies.isEmpty)
    }

    @Test func onlyPlainTextTokensAreForgotten() {
        let tokens = HelpCenterTokens()
        tokens.token = .plainText("old")
        tokens.refreshToken = .function { "current" }

        tokens.forgetPlainText()

        #expect(tokens.token == nil)
        #expect(tokens.refreshToken != nil)
    }
}
