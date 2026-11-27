import XCTest

final class Regression: XCTestCase {
    private func selectTab(_ name: String, in app: XCUIApplication, towardEnd: Bool = true) {
        let tab = app.buttons[name].firstMatch
        for _ in 0..<4 where !tab.isHittable {
            if towardEnd { app.scrollViews.firstMatch.swipeLeft() }
            else { app.scrollViews.firstMatch.swipeRight() }
        }
        XCTAssertTrue(tab.isHittable, name)
        tab.tap()
    }

    private func meterValue(_ label: String, in app: XCUIApplication) -> Double? {
        let text = app.buttons[label].value as? String
        return text?.split(separator: " ").first.flatMap { Double($0) }
    }

    func testStylesAndRecovery() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["Setting"].waitForExistence(timeout: 15), app.debugDescription)
        selectTab("Inputs", in: app)
        let level = app.buttons["Level"]
        XCTAssertTrue(level.exists, app.debugDescription)
        XCTAssertTrue((level.value as? String)?.contains("-30") ?? false, app.debugDescription)
        level.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertTrue((level.value as? String)?.contains("-29.5") ?? false)
        level.tap()
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue((level.value as? String)?.contains("-29.5") ?? false)
        level.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        for _ in 0..<8 { field.typeText(XCUIKeyboardKey.delete.rawValue) }
        field.typeText("-23.3")
        XCTAssertTrue(app.alerts.buttons["OK"].isEnabled)
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue((level.value as? String)?.contains("-23.5") ?? false)
        let mode = app.buttons["Mode"]
        mode.tap()
        app.alerts.buttons["Wide"].tap()
        XCTAssertTrue((mode.value as? String)?.contains("Wide") ?? false)
        XCTAssertTrue(app.buttons["B"].exists, app.debugDescription)
        app.buttons["B"].tap()
        XCTAssertEqual(app.buttons["B"].value as? String, "Selected")
        let gain = app.buttons["Gain"]
        gain.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
            .press(forDuration: 0.1, thenDragTo: gain.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
        XCTAssertNotEqual(gain.value as? String, "-12 dB")
        selectTab("Meters", in: app)
        XCTAssertEqual(meterValue("Level", in: app), -23.5)
        XCTAssertEqual(meterValue("Signal", in: app), 0.5)
        selectTab("Cue", in: app, towardEnd: false)
        app.buttons["Reset Cue"].tap()
        XCTAssertTrue(app.staticTexts["Current Cue: Init"].exists)
        app.buttons.matching(NSPredicate(format: "identifier ENDSWITH %@", "/cue")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Current Cue: Play"].exists)
        selectTab("Counter", in: app, towardEnd: false)
        XCTAssertTrue(app.staticTexts["Counter_Counter: 0.00"].exists)
        app.buttons.matching(NSPredicate(format: "identifier ENDSWITH %@", "/Counter")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Counter_Counter: 1.00"].exists)
        selectTab("Inputs", in: app)
        XCTAssertFalse(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Counter_")).firstMatch.exists)
        level.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 0.6)
        app.activate()
        XCTAssertTrue(level.waitForExistence(timeout: 5))
        XCTAssertFalse(field.exists)
        XCTAssertTrue((level.value as? String)?.contains("-23.5") ?? false)
        selectTab("Touch", in: app)
        let button = app.buttons["Momentary"]
        XCTAssertTrue(button.exists)
        button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.2, thenDragTo: app.buttons["Pad"].coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)))
        XCTAssertEqual(meterValue("Gate", in: app), 0)
        app.buttons["Pad"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.2, thenDragTo: button.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)))
        XCTAssertEqual(meterValue("Gate", in: app), 0)

        selectTab("Motion", in: app, towardEnd: false)
        app.buttons["Set reference"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertGreaterThan(meterValue("Quaternion W", in: app) ?? 0, 0.9)
        for axis in ["Yaw", "Pitch", "Roll", "User acceleration X"] {
            XCTAssertLessThan(abs(meterValue(axis, in: app) ?? .infinity), 0.5, axis)
        }
        selectTab("Bounds", in: app, towardEnd: false)
        let clipped = app.buttons["Clipped"]
        XCTAssertTrue(clipped.exists)
        XCTAssertFalse(app.buttons["Outside"].exists)
        XCTAssertEqual(clipped.frame.maxX, app.frame.maxX, accuracy: 1)
    }
}
