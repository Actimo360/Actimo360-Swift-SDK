/// Give at least one of `email`, `phone` or `externalId`, or the customer is a guest.
public struct User: Equatable, Sendable, Encodable {
    /// The customer's email address.
    public var email: String?
    /// The customer's phone number, in E.164 format.
    public var phone: String?
    /// The customer's full name.
    public var name: String?
    /// The customer's id in your own system.
    public var externalId: String?
    /// Extra details about the customer.
    public var metadata: [String: JSONValue]

    public init(
        email: String? = nil,
        phone: String? = nil,
        name: String? = nil,
        externalId: String? = nil,
        metadata: [String: JSONValue] = [:]
    ) {
        self.email = email
        self.phone = phone
        self.name = name
        self.externalId = externalId
        self.metadata = metadata
    }
}

/// Another name for ``User``, for an app that has its own `User` type. `Actimo360.User` does not work,
/// because `Actimo360` is also the name of a type.
public typealias Actimo360User = User
