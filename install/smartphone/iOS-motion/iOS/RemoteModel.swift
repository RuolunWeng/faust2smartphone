import Foundation

public enum RemoteFailure: Error, Equatable {
    case invalidPairing, invalidMessage, incompatibleHost, refused, fingerprintMismatch, certificateRejected, handshakeTimedOut, closed, unknownControl
}

public struct RemotePairing: Sendable {
    public let relayURL: URL
    let token: String
    let publicKeyPin: String?

    public init(_ link: String) throws {
        guard var parts = URLComponents(string: link),
              let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil,
              ["/remote/", "/remote/index.html"].contains(parts.path),
              let fragment = parts.percentEncodedFragment,
              fragment.utf8.count <= 2048,
              let query = URLComponents(string: "?" + fragment)?.queryItems,
              Set(query.map(\.name)).count == query.count,
              Set(query.map(\.name)).isSubset(of: ["room", "token", "spki"]),
              let room = query.first(where: { $0.name == "room" })?.value,
              let secret = query.first(where: { $0.name == "token" })?.value,
              (1...64).contains(room.utf8.count),
              room.utf8.allSatisfy(Self.isRoomByte),
              (1...256).contains(secret.utf8.count)
        else { throw RemoteFailure.invalidPairing }

        let pinItem = query.first(where: { $0.name == "spki" })
        if let pinItem {
            guard let pin = pinItem.value, pin.utf8.count == 64,
                  pin.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) })
            else { throw RemoteFailure.invalidPairing }
        }

        guard parts.scheme?.lowercased() == "https" else { throw RemoteFailure.invalidPairing }
        parts.scheme = "wss"

        parts.path = "/relay/" + room
        parts.query = nil
        parts.fragment = nil
        guard let address = parts.url else { throw RemoteFailure.invalidPairing }
        relayURL = address
        token = secret
        publicKeyPin = pinItem?.value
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
    let style: String?
    public let group: String?
    let parent: Int
    let remoteEnabled: Bool
    let accelerationAxis: Int?
    let motionMapped: Bool
    public var id: String { address }
    public var isMeter: Bool { ["hbargraph", "vbargraph"].contains(type) }

    var padLayout: [Substring]? {
        guard let fields = shcui?.split(whereSeparator: \.isWhitespace), fields.count == 10,
              fields[1] == "pad" else { return nil }
        let numbers = fields.dropFirst(2).compactMap { Int($0) }
        guard numbers.count == 8, numbers[0...3].allSatisfy({ (0...100).contains($0) }),
              numbers[2] > 0, numbers[3] > 0, numbers[0] + numbers[2] <= 100,
              numbers[1] + numbers[3] <= 100, numbers[4...7].allSatisfy({ (0...255).contains($0) })
        else { return nil }
        return fields
    }
}

public struct RemoteDescriptor: Sendable {
    public let controls: [RemoteControl]
    public let revision: String?
    private let byAddress: [String: RemoteControl]

    public init(json: String) throws {
        guard json.utf8.count <= 1024 * 1024 else { throw RemoteFailure.invalidMessage }
        let tree = try JSONDecoder().decode(Tree.self, from: Data(json.utf8))
        revision = tree.meta?.compactMap { $0["shc_revision"] }.first
        var result: [RemoteControl] = []
        var addresses = Set<String>()
        var itemCount = 0

        func collect(_ nodes: [Node], depth: Int, group: String?, parent: Int) throws {
            guard depth <= 32 else { throw RemoteFailure.invalidMessage }
            for node in nodes {
                itemCount += 1
                guard itemCount <= 4096 else { throw RemoteFailure.invalidMessage }
                if let children = node.items {
                    try collect(children, depth: depth + 1, group: depth == 1 ? node.label : group, parent: itemCount)
                } else if let address = node.address {
                    guard address.hasPrefix("/"), address.utf8.count <= 4096,
                          addresses.insert(address).inserted else { throw RemoteFailure.invalidMessage }
                    result.append(RemoteControl(
                        address: address, label: node.label ?? address, type: node.type,
                        minimum: node.min, maximum: node.max, step: node.step,
                        shcui: node.meta?.compactMap { $0["SHCUI"] }.first,
                        style: node.meta?.compactMap { $0["style"] }.first, group: group,
                        parent: parent, remoteEnabled: !(node.meta ?? []).contains {
                            $0["remote"]?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "off"
                        }, accelerationAxis: Self.accelerationAxis(of: node),
                        motionMapped: (node.meta ?? []).contains { $0["acc"] != nil || $0["gyr"] != nil || $0["motion"] != nil }
                    ))
                }
            }
        }
        try collect(tree.ui, depth: 0, group: nil, parent: 0)
        controls = result
        byAddress = Dictionary(uniqueKeysWithValues: result.map { ($0.address, $0) })
    }

    private static func accelerationAxis(of node: Node) -> Int? {
        guard ["hslider", "vslider", "nentry"].contains(node.type),
              let metadata = node.meta?.compactMap({ $0["acc"] }).first else { return nil }
        let fields = metadata.split(whereSeparator: \.isWhitespace)
        guard fields.count == 5, ["0", "1", "2"].contains(fields[0]) else { return nil }
        return Int(fields[0])
    }

    static func instrumentRevision(metadata: String) -> String? {
        struct Metadata: Decodable { let meta: [[String: String]]? }
        let object = try? JSONDecoder().decode(Metadata.self, from: Data(metadata.utf8))
        return object?.meta?.compactMap { $0["shc_revision"] }.first
    }

    func matchesControls(_ other: RemoteDescriptor) -> Bool {
        guard controls.count == other.controls.count else { return false }
        func matches(_ a: Double?, _ b: Double?) -> Bool {
            if let a, let b { return abs(a - b) <= 0.000001 }
            return a == nil && b == nil
        }
        return other.controls.allSatisfy { item in
            guard let expected = byAddress[item.address] else { return false }
            let legacyPad = expected.type == "checkbox" && item.type == "button" &&
                expected.padLayout == item.padLayout &&
                padAxes(for: expected, allowCheckbox: true) != nil && other.padAxes(for: item) != nil
            return (item.type == expected.type || legacyPad) && item.group == expected.group &&
                item.remoteEnabled == expected.remoteEnabled && item.motionMapped == expected.motionMapped &&
                item.accelerationAxis == expected.accelerationAxis &&
                matches(item.minimum, expected.minimum) && matches(item.maximum, expected.maximum) &&
                matches(item.step, expected.step)
        }
    }

    func padAxes(for gate: RemoteControl, allowCheckbox: Bool = false) -> (RemoteControl, RemoteControl)? {
        guard gate.padLayout != nil, gate.remoteEnabled,
              gate.type == "button" || (allowCheckbox && gate.type == "checkbox") else { return nil }
        func axis(_ suffix: String) -> RemoteControl? {
            guard let axis = byAddress[gate.address + suffix], axis.parent == gate.parent, axis.remoteEnabled,
                  ["hslider", "vslider", "nentry"].contains(axis.type), let min = axis.minimum,
                  let max = axis.maximum, max > min, (max - min).isFinite else { return nil }
            return axis
        }
        guard let x = axis("_X"), let y = axis("_Y") else { return nil }
        return (x, y)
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
    let sensors: String?
    public let values: [String: Double]
    public let meters: [String: Double]

    var assignedAcceleration: [String: Int] {
        guard sensors == "assigned", let group, !group.isEmpty else { return [:] }
        return Dictionary(uniqueKeysWithValues: descriptor.controls.compactMap { control in
            guard control.group == group, control.remoteEnabled, values[control.address] != nil,
                  let axis = control.accelerationAxis else { return nil }
            return (control.address, axis)
        })
    }
}

public enum RemoteEvent: Sendable {
    case parameter(String, Double)
    case meters([String: Double])
    case disconnected
}

// Only the matching-instrument Remote Only panel opts in. Keep the quiet
// interval monotonic and independent of the relay's heartbeat timestamps.
struct RemoteIdleWindow {
    private var last: TimeInterval?
    private var held = Set<String>()

    mutating func ready(at now: TimeInterval) { last = now }

    mutating func changed(_ path: String, gate: Bool, value: Double, at now: TimeInterval) {
        if gate {
            if value == 0 { held.remove(path) } else { held.insert(path) }
        }
        if last != nil { last = now }
    }

    func eligible(at now: TimeInterval) -> Bool {
        guard let last, held.isEmpty else { return false }
        return now - last >= 9
    }
}
