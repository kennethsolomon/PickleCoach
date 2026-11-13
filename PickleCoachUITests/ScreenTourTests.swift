import XCTest

/// Walks through the main features and saves screenshots. Used for marketing material and App Store screenshots.
/// Run with `TEST_RUNNER_SHOTS_DIR=/abs/path xcodebuild test -only-testing:PickleCoachUITests`.
@MainActor
final class ScreenTourTests: XCTestCase {
    private var app: XCUIApplication!
    private var shotsDir: URL?

    override func setUpWithError() throws {
        continueAfterFailure = false
        shotsDir = ProcessInfo.processInfo.environment["SHOTS_DIR"].map { URL(fileURLWithPath: $0) }
        if let shotsDir {
            try FileManager.default.createDirectory(at: shotsDir, withIntermediateDirectories: true)
        }
        app = XCUIApplication()
        app.launch()
    }

    private func snap(_ name: String) throws {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let shotsDir {
            try shot.pngRepresentation.write(to: shotsDir.appendingPathComponent("\(name).png"))
        }
    }

    private func tab(_ label: String) {
        let button = app.tabBars.buttons[label]
        XCTAssertTrue(button.waitForExistence(timeout: 5), "Tab \(label) not found")
        button.tap()
    }

    private func tapCell(_ text: String) {
        let element = app.staticTexts[text].firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: 5), "'\(text)' not found")
        if !element.isHittable { app.swipeUp() }
        element.tap()
    }

    func testFeatureTour() throws {
        try snap("01-learn")

        tab("Rules")
        try snap("02-rules")
        tapCell("The Kitchen (Non-Volley Zone)")
        sleep(2)
        try snap("03-rule-kitchen")
        app.buttons["Listen"].tap()
        sleep(4)
        try snap("04-rule-kitchen-listen")
        app.navigationBars.buttons.firstMatch.tap()

        tab("Learn")
        tapCell("Fundamentals")
        tapCell("The Dink")
        sleep(2)
        try snap("05-lesson-dink")
        app.swipeUp()
        sleep(1)
        try snap("06-lesson-dink-steps")

        tab("Practice")
        tapCell("Cross-Court Dinking")
        sleep(3)
        try snap("07-drill-dink")
        app.swipeUp()
        app.buttons["Start"].tap()
        sleep(3)
        try snap("08-drill-timer")

        tab("Score")
        for team in ["Us", "Us", "Them", "Us"] {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", team)).firstMatch.tap()
        }
        sleep(1)
        try snap("09-score")

        tab("Coach")
        sleep(1)
        try snap("10-coach")
        let suggestion = app.buttons["Can I stand in the kitchen?"]
        if suggestion.waitForExistence(timeout: 3) {
            suggestion.tap()
            sleep(20)
            try snap("11-coach-answer")
        }

        tab("Practice")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Rules Quiz"].tap()
        app.buttons["Start Quiz"].tap()
        sleep(1)
        app.buttons.matching(NSPredicate(format: "label != 'Close'")).element(boundBy: 2).tap()
        sleep(1)
        try snap("12-quiz")
    }
}
