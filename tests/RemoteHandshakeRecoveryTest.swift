import Foundation

// Supply a valid pairing on stdin pointing at a silent, local TCP listener.
@main struct RemoteHandshakeRecoveryTest {
    static func main() async throws {
        let pairing = try RemotePairing(readLine()!)
        for mode in ["cancel", "close", "deadline"] {
            let relay = RemoteRelay()
            let start = ProcessInfo.processInfo.systemUptime
            let task = Task { try await relay.connect(pairing) }
            try await Task.sleep(nanoseconds: 250_000_000)
            if mode == "cancel" { task.cancel() }
            if mode == "close" { await relay.close() }
            do {
                _ = try await task.value
                preconditionFailure("Unexpected connection")
            } catch is CancellationError {
                precondition(mode != "deadline")
            } catch RemoteFailure.handshakeTimedOut {
                precondition(mode == "deadline")
            }
            let elapsed = ProcessInfo.processInfo.systemUptime - start
            precondition(mode == "deadline" ? (7.8...10).contains(elapsed) : elapsed < 2)
            await relay.close()
            print("PASS", mode, elapsed)
        }
    }
}
