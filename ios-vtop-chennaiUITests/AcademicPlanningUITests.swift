import XCTest

final class AcademicPlanningUITests: XCTestCase {
    @MainActor
    func testFinalsPlanShowsSyncedProjection() {
        checkFinalsProjection(launchFixture(), screenshot: "Finals Plan standard")
    }

    @MainActor
    func testFinalsPlanAtAccessibilityTextSize() {
        checkFinalsProjection(launchFixture(largeText: true), screenshot: "Finals Plan accessibility")
    }

    @MainActor
    private func checkFinalsProjection(_ app: XCUIApplication, screenshot: String) {
        app.buttons["Performance"].tap()
        app.buttons["Finals Plan"].tap()
        XCTAssertTrue(app.staticTexts["CS101 · Systems"].waitForExistence(timeout: 5))
        let projection = app.staticTexts["finals-projection-CS101"]
        XCTAssertTrue(projection.exists)
        XCTAssertTrue(projection.label.contains("63"), projection.label)
        capture(app, name: screenshot)
    }

    @MainActor
    func testAttendancePlanPersistsAfterRelaunch() {
        let app = launchFixture()
        app.buttons["Performance"].tap()
        app.buttons["Attendance Planner"].tap()
        app.buttons["attendance-create-1"].tap()
        app.terminate()
        app.launch()
        app.buttons["Performance"].tap()
        app.buttons["Attendance Planner"].tap()
        let saved = app.buttons["attendance-saved-plan"]
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        saved.tap()
        let projection = app.staticTexts["attendance-projected-0"]
        XCTAssertTrue(projection.waitForExistence(timeout: 5))
        XCTAssertTrue(projection.label.contains("75"), projection.label)
        capture(app, name: "Attendance Planner standard")
    }

    @MainActor
    func testReportPreviewIncludesOnlySelectedTerm() {
        let app = launchFixture()
        app.buttons["Performance"].tap()
        app.buttons["Academic Report"].tap()
        app.swipeUp()
        let term = app.switches["Fixture term 1"]
        XCTAssertTrue(term.waitForExistence(timeout: 5))
        term.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        XCTAssertEqual(term.value as? String, "1")
        app.swipeUp()
        let preview = app.descendants(matching: .any)["academic-report-preview"].firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        XCTAssertTrue(preview.label.contains("Fixture term 1"))
        XCTAssertFalse(preview.label.contains("Fixture term 2"))
        capture(app, name: "Academic Report export preview")
    }

    @MainActor
    func testNamedGPAScenarioPersists() {
        let app = launchFixture()
        app.buttons["Performance"].tap()
        let calculator = app.buttons["GPA Calculator"]
        makeVisible(calculator, in: app)
        calculator.tap()
        let name = app.textFields["Scenario name"]
        makeVisible(name, in: app)
        name.tap()
        name.typeText("Stretch plan")
        let save = app.buttons["Save current scenario"]
        makeVisible(save, in: app)
        save.tap()
        app.terminate()
        app.launch()
        app.buttons["Performance"].tap()
        makeVisible(calculator, in: app)
        calculator.tap()
        let scenario = app.buttons.containing(.staticText, identifier: "Stretch plan").firstMatch
        makeVisible(scenario, in: app)
        XCTAssertTrue(scenario.exists)
        XCTAssertTrue(scenario.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "9.00")).firstMatch.exists)
        capture(app, name: "GPA saved scenario")
    }

    @MainActor
    func testFFCSDraftFlagsRepeatedSlots() {
        let app = launchFixture()
        app.buttons["Classes"].tap()
        app.buttons["FFCS Planner"].tap()
        let title = app.textFields["Draft name"]
        title.tap()
        title.typeText("Clash draft")
        app.buttons["Create draft"].tap()
        let draft = app.buttons["Clash draft"]
        makeVisible(draft, in: app)
        draft.tap()
        let fields = app.textFields.matching(identifier: "ffcs-slot-field")
        fields.element(boundBy: 0).tap()
        fields.element(boundBy: 0).typeText("A1")
        app.buttons["Add course"].tap()
        fields.element(boundBy: 1).tap()
        fields.element(boundBy: 1).typeText("A1")
        let clash = app.staticTexts["Course 1 and Course 2: A1"]
        makeVisible(clash, in: app)
        XCTAssertTrue(clash.exists)
        capture(app, name: "FFCS slot clash")
    }

    @MainActor
    private func makeVisible(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !element.isHittable { app.swipeUp() }
    }

    @MainActor
    private func launchFixture(largeText: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["VIT_PLANNING_UI_FIXTURE"] = UUID().uuidString
        if largeText { app.launchEnvironment["VIT_PLANNING_UI_LARGE_TEXT"] = "1" }
        app.launch()
        return app
    }

    @MainActor
    private func capture(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
