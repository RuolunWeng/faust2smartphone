import CryptoKit
import Foundation
import Security

private final class RelaySessionDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    private let pairing: RemotePairing

    private let rejected: @Sendable (RemoteFailure) -> Void

    init(pairing: RemotePairing, rejected: @escaping @Sendable (RemoteFailure) -> Void) {
        self.pairing = pairing
        self.rejected = rejected
    }

    // This optional anchor is configured by the developer in a generated Debug app.
    // An exact host and port keep the lab CA out of other connections.
    func urlSession(
        _ session: URLSession, didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        let origin = challenge.protectionSpace
        if let pin = pairing.publicKeyPin {
            guard origin.authenticationMethod == NSURLAuthenticationMethodServerTrust,
                  let host = pairing.relayURL.host,
                  origin.host.caseInsensitiveCompare(host) == .orderedSame,
                  origin.port == (pairing.relayURL.port ?? 443),
                  let trust = origin.serverTrust,
                  let certificate = (SecTrustCopyCertificateChain(trust) as? [SecCertificate])?.first else {
                rejected(.certificateRejected)
                completionHandler(.cancelAuthenticationChallenge, nil)
                return
            }
            guard Self.matchesPin(certificate, pin: pin) else {
                rejected(.fingerprintMismatch)
                completionHandler(.cancelAuthenticationChallenge, nil)
                return
            }
            guard SecTrustSetPolicies(trust, SecPolicyCreateSSL(true, host as CFString)) == errSecSuccess,
                  SecTrustSetAnchorCertificates(trust, [certificate] as CFArray) == errSecSuccess,
                  SecTrustSetAnchorCertificatesOnly(trust, true) == errSecSuccess,
                  SecTrustEvaluateWithError(trust, nil) else {
                rejected(.certificateRejected)
                completionHandler(.cancelAuthenticationChallenge, nil)
                return
            }
            completionHandler(.useCredential, URLCredential(trust: trust))
            return
        }
        #if DEBUG
        let bundle = Bundle.main
        guard origin.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let host = bundle.object(forInfoDictionaryKey: "SHCLabRelayHost") as? String,
              let port = bundle.object(forInfoDictionaryKey: "SHCLabRelayPort") as? Int,
              origin.host.caseInsensitiveCompare(host) == .orderedSame, origin.port == port,
              let encoded = bundle.object(forInfoDictionaryKey: "SHCLabRelayCA") as? String
        else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        guard let trust = origin.serverTrust,
              let root = Data(base64Encoded: encoded),
              let anchor = SecCertificateCreateWithData(nil, root as CFData),
              SecTrustSetPolicies(trust, SecPolicyCreateSSL(true, origin.host as CFString)) == errSecSuccess,
              SecTrustSetAnchorCertificates(trust, [anchor] as CFArray) == errSecSuccess,
              SecTrustSetAnchorCertificatesOnly(trust, true) == errSecSuccess,
              SecTrustEvaluateWithError(trust, nil) else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        completionHandler(.useCredential, URLCredential(trust: trust))
        #else
        completionHandler(.performDefaultHandling, nil)
        #endif
    }

    private static func matchesPin(_ certificate: SecCertificate, pin: String) -> Bool {
        guard let spki = relaySubjectPublicKeyInfo(SecCertificateCopyData(certificate) as Data) else { return false }
        return SHA256.hash(data: spki).map { String(format: "%02x", $0) }.joined() == pin
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
        completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

// X.509 stores the complete DER SubjectPublicKeyInfo after the subject field.
func relaySubjectPublicKeyInfo(_ certificate: Data) -> Data? {
    let bytes = Array(certificate)
    func consume(_ tag: UInt8, at cursor: inout Int, end: Int) -> Range<Int>? {
        guard cursor + 2 <= end, bytes[cursor] == tag else { return nil }
        cursor += 1
        let first = Int(bytes[cursor])
        cursor += 1
        var length = first
        if first >= 128 {
            let count = first & 127
            guard (1...4).contains(count), cursor + count <= end, bytes[cursor] != 0 else { return nil }
            length = 0
            for byte in bytes[cursor ..< cursor + count] { length = length * 256 + Int(byte) }
            cursor += count
            guard length >= 128 else { return nil }
        }
        guard length <= end - cursor else { return nil }
        let content = cursor ..< cursor + length
        cursor = content.upperBound
        return content
    }

    var cursor = 0
    guard let outer = consume(0x30, at: &cursor, end: bytes.count), cursor == bytes.count else { return nil }
    cursor = outer.lowerBound
    guard let body = consume(0x30, at: &cursor, end: outer.upperBound) else { return nil }
    cursor = body.lowerBound
    if cursor < body.upperBound, bytes[cursor] == 0xa0 {
        guard consume(0xa0, at: &cursor, end: body.upperBound) != nil else { return nil }
    }
    for tag: UInt8 in [0x02, 0x30, 0x30, 0x30, 0x30] {
        guard consume(tag, at: &cursor, end: body.upperBound) != nil else { return nil }
    }
    let start = cursor
    guard consume(0x30, at: &cursor, end: body.upperBound) != nil else { return nil }
    return Data(bytes[start ..< cursor])
}

public actor RemoteRelay {
    private var session: URLSession?
    private var started = false
    private var requestedRetry = false
    private(set) var hostSession: String?
    private(set) var idleInvitation = false
    private var pending: (id: UUID, result: CheckedContinuation<RemoteSnapshot, Error>)?
    private var handshake: Task<Void, Never>?
    private var socket: URLSessionWebSocketTask?
    private var heartbeat: Task<Void, Never>?
    private var inputs: [String] = []
    private var inputIndices: [String: Int] = [:]
    private var outputs: [String] = []
    private var motionSequence = 0

    public init() {}

    public func connect(_ pairing: RemotePairing) async throws -> RemoteSnapshot {
        try await connect(pairing, requestIdleRetry: false)
    }

    func connect(_ pairing: RemotePairing, requestIdleRetry: Bool) async throws -> RemoteSnapshot {
        try Task.checkCancellation()
        guard !started else { throw RemoteFailure.closed }
        requestedRetry = requestIdleRetry && pairing.publicKeyPin != nil
        started = true
        let attempt = UUID()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.waitsForConnectivity = true
        let session = URLSession(configuration: configuration,
                                 delegate: RelaySessionDelegate(pairing: pairing) { [weak self] error in
                                     Task { await self?.fail(attempt, error) }
                                 }, delegateQueue: nil)
        self.session = session
        let task = session.webSocketTask(with: pairing.relayURL)
        task.maximumMessageSize = 512 * 1024
        socket = task

        // iOS 15 can leave a WebSocket send suspended after a rejected TLS challenge.
        // Resolve the caller independently of transport completion, once per attempt.
        let timer = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 8_000_000_000) }
            catch { return }
            await self?.fail(attempt, RemoteFailure.handshakeTimedOut)
        }
        defer { timer.cancel() }
        return try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { result in
                pending = (attempt, result)
                task.resume()
                handshake = Task {
                    do {
                        let snapshot = try await exchange(pairing, using: task)
                        guard pending?.id == attempt else { return }
                        pending = nil
                        handshake = nil
                        result.resume(returning: snapshot)
                    } catch { fail(attempt, error) }
                }
            }
        }, onCancel: { [weak self] in
            Task { await self?.fail(attempt, CancellationError()) }
        })
    }

    private func fail(_ attempt: UUID, _ error: Error) {
        guard let waiting = pending, waiting.id == attempt else { return }
        pending = nil
        close()
        waiting.result.resume(throwing: error)
    }

    private func exchange(_ pairing: RemotePairing, using task: URLSessionWebSocketTask) async throws -> RemoteSnapshot {
        try Task.checkCancellation()
        let id = UUID().uuidString.lowercased()
        try await send(["token": pairing.token, "role": "remote", "id": id], to: task, framed: false)
        guard try await receiveText(from: task) == "ok" else { throw RemoteFailure.refused }
        var hello: [String: Any] = ["type": "hello", "v": 1, "id": id, "token": pairing.token, "mode": "bi"]
        if requestedRetry { hello["idleRetry"] = 1 }
        try await send(hello, to: task)
        let welcome = try await receiveWelcome(from: task)
        if welcome.type == "reject" { throw RemoteFailure.refused }
        guard socket === task, welcome.type == "welcome", welcome.v == 1, welcome.mode == "bi",
              let json = welcome.json, let input = welcome.inputs, let output = welcome.outputs,
              let values = welcome.values, let meters = welcome.outputValues,
              input.count == values.count, output.count == meters.count,
              Set(input).count == input.count, Set(output).count == output.count,
              Set(input).isDisjoint(with: output) else { throw RemoteFailure.incompatibleHost }
        let descriptor = try RemoteDescriptor(json: json)
        let known = Set(descriptor.controls.map(\.address))
        guard Set(input).isSubset(of: known), Set(output).isSubset(of: known)
        else { throw RemoteFailure.incompatibleHost }

        hostSession = welcome.session
        inputs = input
        inputIndices = Dictionary(uniqueKeysWithValues: input.enumerated().map { ($0.element, $0.offset) })
        outputs = output
        startHeartbeat(using: task)
        return RemoteSnapshot(
            descriptor: descriptor, group: welcome.group, sensors: welcome.sensors,
            values: Dictionary(uniqueKeysWithValues: zip(input, values)),
            meters: Dictionary(uniqueKeysWithValues: zip(output, meters))
        )
    }

    public func setParameter(_ address: String, to value: Double) async throws {
        guard let task = socket else { throw RemoteFailure.closed }
        guard let index = inputIndices[address], value.isFinite else { throw RemoteFailure.unknownControl }
        try await send(["type": "param", "i": index, "value": value], to: task)
    }

    func acceleration(x: Double, y: Double, z: Double) async throws {
        guard let task = socket else { throw RemoteFailure.closed }
        guard x.isFinite, y.isFinite, z.isFinite else { return }
        motionSequence += 1
        try await send(["type": "acc", "x": x, "y": y, "z": z,
                        "invert": false, "seq": motionSequence], to: task)
    }

    // A single consumer owns the receive loop for this prototype.
    public func nextEvent() async throws -> RemoteEvent {
        guard let task = socket else { throw RemoteFailure.closed }
        do {
            while socket === task {
                let frame = try await receiveFrame(from: task)
                guard socket === task else { return .disconnected }
                switch frame.type {
                case "sync":
                    guard let index = frame.i, inputs.indices.contains(index), let value = frame.value
                    else { throw RemoteFailure.invalidMessage }
                    return .parameter(inputs[index], value)
                case "out":
                    guard let values = frame.values else { throw RemoteFailure.invalidMessage }
                    let indices = frame.indices ?? Array(values.indices)
                    guard indices.count == values.count, Set(indices).count == indices.count,
                          indices.allSatisfy(outputs.indices.contains) else { throw RemoteFailure.invalidMessage }
                    return .meters(Dictionary(uniqueKeysWithValues: zip(indices.map { outputs[$0] }, values)))
                case "bye":
                    idleInvitation = requestedRetry && frame.reason == "idle-expired-v1" && hostSession?.isEmpty == false
                    close()
                    return .disconnected
                case "chunk":
                    throw RemoteFailure.incompatibleHost
                default:
                    continue
                }
            }
            return .disconnected
        } catch {
            if socket === task { close() }
            throw error
        }
    }

    public func disconnect() async {
        guard let task = socket, pending == nil else { close(); return }
        heartbeat?.cancel()
        let deadline = Task {
            do { try await Task.sleep(nanoseconds: 500_000_000) }
            catch { return }
            closeIfCurrent(task)
        }
        defer { deadline.cancel() }
        try? await send(["type": "bye", "reason": "bye"], to: task)
        closeIfCurrent(task)
    }

    public func close() {
        started = true
        let waiting = pending
        pending = nil
        handshake?.cancel()
        handshake = nil
        waiting?.result.resume(throwing: CancellationError())
        heartbeat?.cancel()
        heartbeat = nil
        socket?.cancel(with: .normalClosure, reason: nil)
        session?.invalidateAndCancel()
        session = nil
        socket = nil
        inputs = []
        inputIndices = [:]
        outputs = []
    }

    private func startHeartbeat(using task: URLSessionWebSocketTask) {
        heartbeat = Task { [weak self] in
            var sequence = 0
            do {
                while !Task.isCancelled {
                    try await Task.sleep(nanoseconds: 1_000_000_000)
                    guard let self else { return }
                    sequence += 1
                    try await self.send([
                        "type": "ping", "s": sequence, "t0": ProcessInfo.processInfo.systemUptime * 1000
                    ], to: task)
                }
            } catch {
                if !Task.isCancelled { await self?.closeIfCurrent(task) }
            }
        }
    }

    private func closeIfCurrent(_ task: URLSessionWebSocketTask) {
        if socket === task { close() }
    }

    private func send(_ value: [String: Any], to task: URLSessionWebSocketTask, framed: Bool = true) async throws {
        let bytes = try JSONSerialization.data(withJSONObject: value)
        let json = String(decoding: bytes, as: UTF8.self)
        try await task.send(.string(framed ? "c" + json : json))
    }

    private func receiveText(from task: URLSessionWebSocketTask) async throws -> String {
        guard case let .string(text) = try await task.receive() else { throw RemoteFailure.invalidMessage }
        return text
    }

    private func receiveFrameData(from task: URLSessionWebSocketTask) async throws -> Data {
        let text = try await receiveText(from: task)
        guard let prefix = text.first, prefix == "c" || prefix == "s" else { throw RemoteFailure.invalidMessage }
        return Data(text.dropFirst().utf8)
    }

    private func receiveFrame(from task: URLSessionWebSocketTask) async throws -> Frame {
        try await JSONDecoder().decode(Frame.self, from: receiveFrameData(from: task))
    }

    private func receiveWelcome(from task: URLSessionWebSocketTask) async throws -> Frame {
        var assembler = RelayWelcomeChunks()
        while socket === task {
            let data = try await receiveFrameData(from: task)
            if let welcome = try assembler.accept(data) {
                return try JSONDecoder().decode(Frame.self, from: welcome)
            }
        }
        throw RemoteFailure.closed
    }

    private struct Frame: Decodable {
        let type: String
        let v: Int?
        let mode: String?
        let json: String?
        let group: String?
        let sensors: String?
        let session, reason: String?
        let inputs: [String]?
        let outputs: [String]?
        let values: [Double]?
        let outputValues: [Double]?
        let i: Int?
        let indices: [Int]?
        let value: Double?

        private enum Key: String, CodingKey {
            case type, v, mode, json, group, sensors, session, reason, inputs, outputs, values, outputValues, i, value
        }

        init(from decoder: Decoder) throws {
            let fields = try decoder.container(keyedBy: Key.self)
            type = try fields.decode(String.self, forKey: .type)
            session = type == "welcome" ? try fields.decodeIfPresent(String.self, forKey: .session) : nil
            reason = type == "bye" ? try fields.decodeIfPresent(String.self, forKey: .reason) : nil
            v = try fields.decodeIfPresent(Int.self, forKey: .v)
            mode = try fields.decodeIfPresent(String.self, forKey: .mode)
            json = try fields.decodeIfPresent(String.self, forKey: .json)
            group = try fields.decodeIfPresent(String.self, forKey: .group)
            sensors = try fields.decodeIfPresent(String.self, forKey: .sensors)
            inputs = try fields.decodeIfPresent([String].self, forKey: .inputs)
            outputs = try fields.decodeIfPresent([String].self, forKey: .outputs)
            values = try fields.decodeIfPresent([Double].self, forKey: .values)
            outputValues = try fields.decodeIfPresent([Double].self, forKey: .outputValues)
            i = type == "sync" ? try fields.decodeIfPresent(Int.self, forKey: .i) : nil
            indices = type == "out" ? try fields.decodeIfPresent([Int].self, forKey: .i) : nil
            value = try fields.decodeIfPresent(Double.self, forKey: .value)
        }
    }
}

struct RelayWelcomeChunks {
    private struct Header: Decodable { let type: String }
    private struct Chunk: Decodable { let id: Int; let part: Int; let of: Int }
    private static let payloadKey = try! NSRegularExpression(pattern: #"[{,]\s*"data"\s*:\s*""#)
    private static let maxLength = 4 * 1024 * 1024
    private var encoded = Data([34])
    private var id: Int?
    private var count = 0
    private var next = 0

    mutating func accept(_ data: Data) throws -> Data? {
        let decoder = JSONDecoder()
        let text = String(decoding: data, as: UTF8.self)
        let payload = try Self.escapedPayload(in: text)
        var header = data
        if let payload {
            // Some Foundation versions validate every string before decoding
            // fields. Hide a possible split surrogate in the chunk body.
            header = Data(text.utf8[..<payload.startIndex])
            header.append(contentsOf: text.utf8[payload.endIndex...])
        }
        guard try decoder.decode(Header.self, from: header).type == "chunk" else {
            guard id == nil else { throw RemoteFailure.invalidMessage }
            return data
        }
        let chunk = try decoder.decode(Chunk.self, from: header)
        guard let payload, !payload.isEmpty,
              (0...9_007_199_254_740_991).contains(chunk.id),
              (1...4096).contains(chunk.of), (0..<chunk.of).contains(chunk.part)
        else { throw RemoteFailure.invalidMessage }
        if id == nil && chunk.part == 0 {
            id = chunk.id
            count = chunk.of
        }
        guard id == chunk.id, count == chunk.of, next == chunk.part else {
            throw RemoteFailure.invalidMessage
        }

        // Relay splits the original JSON by UTF-16 units. Join the escaped
        // payloads before decoding a character split between two frames.
        guard payload.count <= Self.maxLength * 6 - encoded.count else {
            throw RemoteFailure.invalidMessage
        }
        encoded.append(contentsOf: payload)
        next += 1
        guard next == count else { return nil }
        encoded.append(34)
        let message = try decoder.decode(String.self, from: encoded)
        guard message.utf16.count <= Self.maxLength else { throw RemoteFailure.invalidMessage }
        let welcome = Data(message.utf8)
        guard try decoder.decode(Header.self, from: welcome).type == "welcome" else {
            throw RemoteFailure.invalidMessage
        }
        self = Self()
        return welcome
    }

    private static func escapedPayload(in text: String) throws -> String.UTF8View.SubSequence? {
        guard let match = payloadKey.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
        else { return nil }
        let start = String.Index(utf16Offset: NSMaxRange(match.range), in: text)
        let tail = text.utf8[start...]
        var escaped = false
        for index in tail.indices {
            let byte = tail[index]
            if byte == 34 && !escaped { return tail[..<index] }
            escaped = byte == 92 && !escaped
        }
        throw RemoteFailure.invalidMessage
    }
}
