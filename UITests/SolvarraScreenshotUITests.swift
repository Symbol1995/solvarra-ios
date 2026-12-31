import XCTest

final class SolvarraScreenshotUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private var suffix = ""

    private func snap(_ name: String, _ app: XCUIApplication) {
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "App is not in foreground for \(name)")
        guard app.state == .runningForeground else { return }

        if name == "shot_5_offline" {
            let welcome = suffix == "de_" ? "Willkommen zurück!" : "Welcome Back!"
            XCTAssertTrue(app.staticTexts[welcome].waitForExistence(timeout: 10), "Offline rewards dialog is missing")
        } else {
            XCTAssertTrue(app.buttons["tab_0"].waitForExistence(timeout: 10), "Game navigation is missing for \(name)")
        }
        guard app.state == .runningForeground else { return }

        let shot = XCUIScreen.main.screenshot()
        XCTAssertEqual(app.state, .runningForeground, "App exited while capturing \(name)")
        let att = XCTAttachment(screenshot: shot)
        att.name = suffix + name
        att.lifetime = .keepAlways
        add(att)
    }

    func testCaptureStoreScreenshots() throws {
        capture(language: nil)
    }

    func testCaptureGermanStoreScreenshots() throws {
        suffix = "de_"
        capture(language: "de")
    }

    private func capture(language: String?) {
        let app = XCUIApplication()
        let extra = language == "de" ? ["--screenshot-de"] : []
        app.launchArguments = ["--screenshot-mode"] + extra
        app.launch()
        XCTAssertTrue(app.buttons["tab_0"].waitForExistence(timeout: 20), "App did not finish launching")
        guard app.state == .runningForeground else { return }
        sleep(2)

        // Tap arena twice to trigger crisp combat slash + floating damage numbers
        let arena = app.otherElements["battle_arena"]
        if arena.waitForExistence(timeout: 5) {
            arena.tap()
            usleep(180_000)
            arena.tap()
        }
        snap("shot_1_battle", app)

        // Heroes tab
        app.buttons["tab_1"].tap()
        sleep(1)
        snap("shot_2_heroes", app)

        // Gear tab
        app.buttons["tab_2"].tap()
        sleep(1)
        snap("shot_3_gear", app)

        // Rekindle tab
        app.buttons["tab_3"].tap()
        sleep(1)
        snap("shot_4_rekindle", app)

        // More (Quests / Shop / Settings) tab
        app.buttons["tab_4"].tap()
        sleep(1)
        snap("shot_6_more", app)

        // Relaunch with Offline Earnings showcase modal
        app.terminate()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 10))
        app.launchArguments = ["--screenshot-mode", "--show-offline"] + extra
        app.launch()
        sleep(2)
        snap("shot_5_offline", app)
    }
}
