// The example against a host that only grants let in (grant-server.py): the environment says where it is (SERVER) and which
// folder of the computer's to use (FOLDER, a temporary one with hello.txt in it). What the host was told and what is in the
// folder afterwards is the script's to look at.
import XCTest

final class ViewerTests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-server", env["SERVER"] ?? "", "-folder", env["FOLDER"] ?? "/nonexistent", "-AppleLanguages", "(en)"]
        app.launch()
    }
    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    @discardableResult private func wait(_ e: XCUIElement, _ s: TimeInterval = 20) -> XCUIElement { XCTAssertTrue(e.waitForExistence(timeout: s), "\(e)"); return e }
    private func says(_ id: String, _ text: String, _ s: TimeInterval = 25) {
        let e = any(id), p = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND label == %@", text), object: e)
        XCTAssertEqual(XCTWaiter.wait(for: [p], timeout: s), .completed, "\(id) says \(e.exists ? e.label : "nothing"), not \(text)")
    }
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    /// The picture, a click, a file from there, one sent; then the same grant again is told apart, and another one helps.
    func testWork() {
        wait(any("Work")).tap()
        says("status", "Live")
        let s = wait(any("screen"))
        s.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()
        sleep(1)
        shot("work")
        wait(any("files")).tap()
        wait(any("entry-hello.txt")).tap()
        wait(app.buttons["Download"].firstMatch).tap()
        wait(any("transfers")).tap()
        wait(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Done ·'")).firstMatch)
        shot("transfers")
        app.navigationBars.buttons["Done"].firstMatch.tap()
        wait(any("close-tool")).tap()
        wait(any("note")).tap()
        any("files").tap()
        wait(any("entry-note.txt"))
        shot("files")
        any("close-tool").tap()
        any("close").tap()

        wait(any("used")).tap()
        says("why", "The grant was used before.")
        shot("used")
        any("another").tap()
        says("status", "Live")
        any("close").tap()
    }
    /// Only watched: the picture, no click goes there, no files.
    func testWatch() {
        wait(any("Watch")).tap()
        says("status", "Live, only watched")
        any("screen").coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()
        sleep(1)
        XCTAssertFalse(any("files").exists)
        XCTAssertFalse(any("keyboard").exists)
        shot("watch")
    }
    /// The files without a picture.
    func testFiles() {
        wait(any("Files only")).tap()
        wait(any("entry-hello.txt"), 25)
        shot("files-only")
        any("close-tool").tap()
        says("status", "Connected")
        XCTAssertFalse(any("screen").exists)
    }
}
