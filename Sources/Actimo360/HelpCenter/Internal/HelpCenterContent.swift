struct HelpCenterContent: Equatable, Sendable, Encodable {
    let tenantSlug: String
    let portalId: String
    let treeId: String
    var user: User? = nil
    var categoryTags: [String] = []
    var filterTags: [String] = []
    var formInitializers: [String: JSONValue] = [:]

    static func validated(tenantSlug: String, portalId: String, treeId: String) throws -> HelpCenterContent {
        for (name, value) in [("tenantSlug", tenantSlug), ("portalId", portalId), ("treeId", treeId)]
        where value.allSatisfy(\.isWhitespace) {
            throw Actimo360Error(message: "\(name) must not be blank")
        }
        return HelpCenterContent(tenantSlug: tenantSlug, portalId: portalId, treeId: treeId)
    }
}

extension Array where Element == String {
    /// Adds the new tags at the end, without repeating any.
    func adding(_ tags: [String]) -> [String] {
        tags.reduce(into: self) { result, tag in
            if !result.contains(tag) { result.append(tag) }
        }
    }

    func removing(_ tags: [String]) -> [String] {
        filter { !tags.contains($0) }
    }
}
