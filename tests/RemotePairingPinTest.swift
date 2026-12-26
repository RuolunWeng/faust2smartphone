import Foundation

@main struct RemotePairingPinTest {
    static func main() async throws {
        let link = readLine()!
        let pairing = try RemotePairing(link)
        let pin = pairing.publicKeyPin!
        precondition((try? RemotePairing(link + "&spki=" + pin)) == nil)
        precondition((try? RemotePairing(link.replacingOccurrences(of: pin, with: "bad"))) == nil)
        precondition((try? RemotePairing(link.replacingOccurrences(of: "https:", with: "http:"))) == nil)
        precondition((try? RemotePairing(link.replacingOccurrences(of: "spki=" + pin, with: "spki"))) == nil)
        let relay = RemoteRelay()
        let snapshot = try await relay.connect(pairing)
        let touch = snapshot.descriptor.controls.first { $0.address.hasSuffix("/Touch") }!.address
        let level = snapshot.descriptor.controls.first { $0.address.hasSuffix("/Level") }!.address
        try await relay.setParameter(touch, to: 1)
        while true {
            if case let .meters(values) = try await relay.nextEvent(), let peak = values[level], peak > 0.01 {
                print("PASS Swift matching pin, Level", peak)
                break
            }
        }
        try await relay.setParameter(touch, to: 0)
        while true {
            if case let .meters(values) = try await relay.nextEvent(), values[level] == 0 { break }
        }
        await relay.disconnect()
        print("PASS Swift release and disconnect")

        let changed = String(pin.dropLast()) + (pin.last == "0" ? "1" : "0")
        let wrong = link.replacingOccurrences(of: pin, with: changed)
        let unpinned = link.replacingOccurrences(of: "&spki=" + pin, with: "")
        for (label, invalid) in [("wrong pin", wrong), ("untrusted certificate without pin", unpinned)] {
            let attempt = RemoteRelay()
            do {
                _ = try await attempt.connect(RemotePairing(invalid))
                preconditionFailure("Accepted " + label)
            } catch RemoteFailure.fingerprintMismatch {
                precondition(label == "wrong pin")
                print("PASS Swift rejected wrong pin")
            } catch RemoteFailure.certificateRejected {
                precondition(label == "untrusted certificate without pin")
                print("PASS Swift rejected " + label)
            } catch let error as URLError {
                precondition(label == "untrusted certificate without pin")
                precondition([.cancelled, .userCancelledAuthentication, .serverCertificateUntrusted,
                              .secureConnectionFailed].contains(error.code))
                print("PASS Swift rejected " + label)
            }
        }
    }
}
