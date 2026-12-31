import XCTest

final class SolvarraScreenshotUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private var suffix = ""

    private func snap(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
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
        sleep(2)

        // Tap arena twice to trigger crisp combat slash + floating damage numbers
        let arena = app.otherElements["battle_arena"]
        if arena.waitForExistence(timeout: 5) {
            arena.tap()
            usleep(180_000)
            arena.tap()
        }
        snap("shot_1_battle")

        // Heroes tab
        app.buttons["tab_1"].tap()
        sleep(1)
        snap("shot_2_heroes")

        // Gear tab
        app.buttons["tab_2"].tap()
        sleep(1)
        snap("shot_3_gear")

        // Rekindle tab
        app.buttons["tab_3"].tap()
        sleep(1)
        snap("shot_4_rekindle")

        // More (Quests / Shop / Settings) tab
        app.buttons["tab_4"].tap()
        sleep(1)
        snap("shot_6_more")

        // Relaunch with Offline Earnings showcase modal
        app.terminate()
        app.launchArguments = ["--screenshot-mode", "--show-offline"] + extra
        app.launch()
        sleep(2)
        snap("shot_5_offline")
    }
}
