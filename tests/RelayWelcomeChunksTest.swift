import Foundation

@main
struct RelayWelcomeChunksTest {
    private static func bytes(_ text: String) -> Data { Data(text.utf8) }

    private static func rejects(_ data: String, with assembler: inout RelayWelcomeChunks) {
        do {
            _ = try assembler.accept(bytes(data))
            preconditionFailure("Invalid Relay chunk accepted")
        } catch {}
    }

    static func main() throws {
        var assembler = RelayWelcomeChunks()
        let plain = bytes(#"{"type":"welcome"}"#)
        let ordinary = try assembler.accept(plain)
        precondition(ordinary == plain)

        let first = #"{"type":"chunk","id":1,"part":0,"of":2,"data":"{\"type\":\"welcome\",\"json\":\"\ud83c"}"#
        let second = #"{"type":"chunk","id":1,"part":1,"of":2,"data":"\udfb5\"}"}"#
        let partial = try assembler.accept(bytes(first))
        precondition(partial == nil)
        let assembled = try assembler.accept(bytes(second))
        precondition(assembled == bytes(#"{"type":"welcome","json":"🎵"}"#))

        rejects(second, with: &assembler)
        _ = try assembler.accept(bytes(first))
        rejects(#"{"type":"chunk","id":2,"part":1,"of":2,"data":"other ID"}"#, with: &assembler)
        assembler = RelayWelcomeChunks()
        _ = try assembler.accept(bytes(first))
        rejects(#"{"type":"welcome"}"#, with: &assembler)
        assembler = RelayWelcomeChunks()
        rejects(#"{"type":"chunk","id":1,"part":0,"of":4097,"data":"too many parts"}"#, with: &assembler)
        rejects(#"{"type":"chunk","id":1,"part":0,"of":1,"data":"{\"type\":\"out\"}"}"#, with: &assembler)
        print("PASS ordinary welcome, split UTF-16 character and invalid sequences")

        if let expected = CommandLine.arguments.dropFirst().first.flatMap(Int.init) {
            assembler = RelayWelcomeChunks()
            var welcome: Data?
            var count = 0
            while let line = readLine() {
                precondition(welcome == nil && line.first == "c")
                welcome = try assembler.accept(Data(line.dropFirst().utf8))
                count += 1
            }
            guard let welcome,
                  let message = try JSONSerialization.jsonObject(with: welcome) as? [String: Any],
                  let inputs = message["inputs"] as? [String], inputs.count == expected,
                  let outputs = message["outputs"] as? [String], outputs.count == 2,
                  let description = message["json"] as? String else {
                preconditionFailure("Incomplete chunked welcome")
            }
            precondition(count > 1)
            precondition(tryDescriptorCount(description) == expected + 2)
            print("PASS \(count) official Relay frames reconstructed")
        }
    }

    private static func tryDescriptorCount(_ description: String) -> Int? {
        (try? RemoteDescriptor(json: description))?.controls.count
    }
}
