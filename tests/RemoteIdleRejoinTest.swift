import Foundation

// Supply a pinned fixture link on stdin. The host must suppress heartbeats
// after the fourth ping on both connections while leaving TLS intact.
@main struct RemoteIdleRejoinTest {
    static func main() async throws {
        var quiet = RemoteIdleWindow()
        precondition(!quiet.eligible(at: 20))
        quiet.ready(at: 20)
        precondition(!quiet.eligible(at: 28.99) && quiet.eligible(at: 29))
        quiet.changed("first", gate: true, value: 1, at: 30)
        quiet.changed("second", gate: true, value: 1, at: 31)
        quiet.changed("first", gate: true, value: 0, at: 32)
        precondition(!quiet.eligible(at: 50))
        quiet.changed("second", gate: true, value: 0, at: 51)
        quiet.changed("gain", gate: false, value: 1, at: 59)
        precondition(!quiet.eligible(at: 67) && quiet.eligible(at: 68))
        print("PASS quiet window and held gates")
        let link = readLine()!
        let pairing = try RemotePairing(link)
        let pin = pairing.publicKeyPin!
        let first = RemoteRelay()
        let initial = try await first.connect(pairing, requestIdleRetry: true)
        let room = await first.hostSession
        precondition(room?.isEmpty == false)
        while true {
            if case .disconnected = try await first.nextEvent() { break }
        }
        let invited = await first.idleInvitation
        precondition(invited)
        print("PASS explicit idle invitation")
        try await Task.sleep(nanoseconds: 1_500_000_000)
        let second = RemoteRelay()
        let fresh = try await second.connect(pairing)
        let freshRoom = await second.hostSession
        precondition(room == freshRoom && initial.descriptor.revision == fresh.descriptor.revision)
        precondition(initial.descriptor.matchesControls(fresh.descriptor))
        precondition(initial.values == fresh.values)
        let start = ProcessInfo.processInfo.systemUptime
        do {
            while true {
                if case .disconnected = try await second.nextEvent() { break }
            }
        } catch let error as NSError where error.domain == NSPOSIXErrorDomain &&
                error.code == Int(POSIXErrorCode.ENOTCONN.rawValue) {
            // A non-opted-in lease expires by closing the socket without an invitation.
        }
        precondition(ProcessInfo.processInfo.systemUptime - start >= 12)
        let again = await second.idleInvitation
        precondition(!again)
        print("PASS fresh snapshot and no second invitation")
        let altered = String(pin.dropLast()) + (pin.last == "0" ? "1" : "0")
        let rejected = RemoteRelay()
        do {
            _ = try await rejected.connect(RemotePairing(link.replacingOccurrences(of: pin, with: altered)),
                                           requestIdleRetry: true)
            preconditionFailure("Unexpected trust")
        } catch RemoteFailure.fingerprintMismatch {
            let retry = await rejected.idleInvitation
            precondition(!retry)
            print("PASS pin rejection without invitation")
        }
    }
}
