import Foundation

public enum RemoteFailure: Error, Equatable {
    case invalidPairing, invalidMessage, incompatibleHost, refused, handshakeTimedOut, closed, unknownControl
}

public struct RemotePairing: Sendable {
    public let relayURL: URL
    let token: String

    public init(_ link: String) throws {
        guard var parts = URLComponents(string: link),
              let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil,
              ["/remote/", "/remote/index.html"].contains(parts.path),
              let fragment = parts.percentEncodedFragment,
              fragment.utf8.count <= 2048,
              let query = URLComponents(string: "?" + fragment)?.queryItems,
              query.count == 2,
              let room = query.first(where: { $0.name == "room" })?.value,
              let secret = query.first(where: { $0.name == "token" })?.value,
              (1...64).contains(room.utf8.count),
              room.utf8.allSatisfy(Self.isRoomByte),
              (1...256).contains(secret.utf8.count)
        else { throw RemoteFailure.invalidPairing }

        guard parts.scheme?.lowercased() == "https" else { throw RemoteFailure.invalidPairing }
        parts.scheme = "wss"

        parts.path = "/relay/" + room
        parts.query = nil
        parts.fragment = nil
        guard let address = parts.url else { throw RemoteFailure.invalidPairing }
        relayURL = address
        token = secret
    }

    private static func isRoomByte(_ byte: UInt8) -> Bool {
        (48...57).contains(byte) || (65...90).contains(byte) ||
        (97...122).contains(byte) || byte == 45 || byte == 95
    }
}

public struct RemoteControl: Sendable, Identifiable {
    public let address: String
    public let label: String
    public let type: String
    public let minimum: Double?
    public let maximum: Double?
    public let step: Double?
    public let shcui: String?
    public let group: String?
    public var id: String { address }
    public var isMeter: Bool { ["hbargraph", "vbargraph"].contains(type) }
}

public struct RemoteDescriptor: Sendable {
    public let controls: [RemoteControl]
    public let revision: String?

    public init(json: String) throws {
        guard json.utf8.count <= 1024 * 1024 else { throw RemoteFailure.invalidMessage }
        let tree = try JSONDecoder().decode(Tree.self, from: Data(json.utf8))
        revision = tree.meta?.compactMap { $0["shc_revision"] }.first
        var result: [RemoteControl] = []
        var addresses = Set<String>()
        var itemCount = 0

        func collect(_ nodes: [Node], depth: Int, group: String?) throws {
            guard depth <= 32 else { throw RemoteFailure.invalidMessage }
            for node in nodes {
                itemCount += 1
                guard itemCount <= 4096 else { throw RemoteFailure.invalidMessage }
                if let children = node.items {
                    try collect(children, depth: depth + 1, group: depth == 1 ? node.label : group)
                } else if let address = node.address {
                    guard address.hasPrefix("/"), address.utf8.count <= 4096,
                          addresses.insert(address).inserted else { throw RemoteFailure.invalidMessage }
                    result.append(RemoteControl(
                        address: address, label: node.label ?? address, type: node.type,
                        minimum: node.min, maximum: node.max, step: node.step,
                        shcui: node.meta?.compactMap { $0["SHCUI"] }.first, group: group
                    ))
                }
            }
        }
        try collect(tree.ui, depth: 0, group: nil)
        controls = result
    }

    static func instrumentRevision(metadata: String) -> String? {
        struct Metadata: Decodable { let meta: [[String: String]]? }
        let object = try? JSONDecoder().decode(Metadata.self, from: Data(metadata.utf8))
        return object?.meta?.compactMap { $0["shc_revision"] }.first
    }

    func matchesControls(_ other: RemoteDescriptor) -> Bool {
        guard controls.count == other.controls.count else { return false }
        let local = Dictionary(uniqueKeysWithValues: controls.map { ($0.address, $0) })
        func matches(_ a: Double?, _ b: Double?) -> Bool {
            if let a, let b { return abs(a - b) <= 0.000001 }
            return a == nil && b == nil
        }
        return other.controls.allSatisfy { item in
            guard let expected = local[item.address] else { return false }
            return item.type == expected.type && item.group == expected.group &&
                matches(item.minimum, expected.minimum) && matches(item.maximum, expected.maximum) &&
                matches(item.step, expected.step)
        }
    }

    private struct Tree: Decodable {
        let ui: [Node]
        let meta: [[String: String]]?
    }
    private struct Node: Decodable {
        let type: String
        let label: String?
        let address: String?
        let min: Double?
        let max: Double?
        let step: Double?
        let meta: [[String: String]]?
        let items: [Node]?
    }
}

public struct RemoteSnapshot: Sendable {
    public let descriptor: RemoteDescriptor
    public let group: String?
    public let values: [String: Double]
    public let meters: [String: Double]
}

public enum RemoteEvent: Sendable {
    case parameter(String, Double)
    case meters([String: Double])
    case disconnected
}
