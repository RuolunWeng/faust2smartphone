import Foundation

@main
struct RemotePadContract {
    static func main() throws {
        func descriptor(gate: String, xMaximum: Double = 1, includeY: Bool = true,
                        axisOff: Bool = false, splitGroup: Bool = false,
                        layout: String = "Touch pad 4 4 60 50 80 160 220 200",
                        latch: String = "checkbox") throws -> RemoteDescriptor {
            let xMeta = axisOff ? #", "meta": [{"remote": "off"}]"# : ""
            let y = #"{"type":"hslider","address":"/Pad_Y","min":1,"max":5,"step":0.01}"#
            let pad = """
                {"type":"\(gate)","address":"/Pad","meta":[{"SHCUI":"\(layout)"}]},
                {"type":"hslider","address":"/Pad_X","min":-1,"max":\(xMaximum),"step":0.01\(xMeta)},
                {"type":"\(latch)","address":"/Latch"}
                """
            let inlineY = includeY && !splitGroup ? "," + y : ""
            let other = includeY && splitGroup ? """
                ,{"type":"vgroup","label":"Right","items":[\(y)]}
                """ : ""
            return try RemoteDescriptor(json: """
                {"ui":[{"type":"vgroup","items":[
                  {"type":"vgroup","label":"Left","items":[\(pad)\(inlineY)]}\(other)
                ]}]}
                """)
        }
        func check(_ actual: Bool, _ message: String) {
            if !actual { fatalError(message) }
        }

        let local = try descriptor(gate: "checkbox")
        let relayed = try descriptor(gate: "button")
        check(local.matchesControls(relayed), "Validated legacy Pad projection failed")
        check(!relayed.matchesControls(local), "Projection must be directional")
        let modifiedRange = try descriptor(gate: "button", xMaximum: 2)
        check(!local.matchesControls(modifiedRange), "Altered Pad range was accepted")
        let modifiedLayout = try descriptor(gate: "button", layout: "Touch pad 5 5 60 50 80 160 220 200")
        check(!local.matchesControls(modifiedLayout), "Altered Pad layout was accepted")
        let modifiedLatch = try descriptor(gate: "button", latch: "button")
        check(!local.matchesControls(modifiedLatch), "Ordinary checkbox was accepted as a button")
        let missingAxis = try descriptor(gate: "checkbox", includeY: false)
        let projectedMissing = try descriptor(gate: "button", includeY: false)
        check(!missingAxis.matchesControls(projectedMissing), "Pad with a missing axis was accepted")
        let remoteOff = try descriptor(gate: "checkbox", axisOff: true)
        let projectedOff = try descriptor(gate: "button", axisOff: true)
        check(!remoteOff.matchesControls(projectedOff), "Pad with a disabled axis was accepted")
        let split = try descriptor(gate: "checkbox", splitGroup: true)
        let projectedSplit = try descriptor(gate: "button", splitGroup: true)
        check(!split.matchesControls(projectedSplit), "An axis outside the Pad group was accepted")
        print("PASS legacy Pad projection and strict rejection cases")
    }
}
