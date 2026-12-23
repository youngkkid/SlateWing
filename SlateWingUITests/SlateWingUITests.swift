import XCTest
final class SlateWingUITests:XCTestCase{
    func testPackingJourney(){
        let app=XCUIApplication();app.launch()
        if app.buttons["Continue"].waitForExistence(timeout:4){app.buttons["Continue"].tap();app.buttons["Open departures"].tap()}
        let name="Weekend "+UUID().uuidString.prefix(5)
        XCTAssertTrue(app.buttons["newTrip"].waitForExistence(timeout:5));app.buttons["newTrip"].tap()
        app.buttons["tripSave"].tap();XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout:3));app.alerts.buttons["OK"].tap()
        app.textFields["tripName"].tap();app.textFields["tripName"].typeText(String(name));app.buttons["tripSave"].tap()
        let trip=app.buttons["trip-\(name)"];XCTAssertTrue(trip.waitForExistence(timeout:5));trip.tap()
        app.staticTexts["Bags & limits"].tap();app.buttons["addBag"].tap()
        app.textFields["bagName"].tap();app.textFields["bagName"].typeText("Cabin")
        app.textFields["bagLimit"].tap();app.textFields["bagLimit"].typeText("8")
        app.buttons["bagSave"].tap()
        XCTAssertTrue(app.staticTexts["Cabin"].waitForExistence(timeout:5))
        app.navigationBars.buttons.firstMatch.tap()
        app.staticTexts["Checklist"].tap();app.buttons["addItem"].tap()
        app.textFields["itemName"].tap();app.textFields["itemName"].typeText("Camera")
        let mass=app.textFields["itemMass"];if !mass.isHittable{app.swipeUp()};mass.tap();mass.typeText("1.2")
        app.buttons["itemSave"].tap()
        XCTAssertTrue(app.buttons["pack-Camera"].waitForExistence(timeout:5));app.buttons["pack-Camera"].tap()
        XCTAssertEqual(app.staticTexts["packedCount"].label,"1 of 1 packed")
        let shot=XCTAttachment(screenshot:XCUIScreen.main.screenshot());shot.name="Packing checklist";shot.lifetime = .keepAlways;add(shot)
        app.terminate();app.launch();XCTAssertTrue(trip.waitForExistence(timeout:5));trip.tap()
        app.staticTexts["Checklist"].tap();XCTAssertEqual(app.staticTexts["packedCount"].label,"1 of 1 packed")
        app.navigationBars.buttons.firstMatch.tap();app.navigationBars.buttons.firstMatch.tap()
        app.staticTexts["Achievements"].tap();XCTAssertTrue(app.staticTexts["Achievements"].waitForExistence(timeout:5))
    }
}

