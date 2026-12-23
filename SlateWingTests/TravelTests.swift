import XCTest
@testable import SlateWing
final class TravelTests:XCTestCase{
    func testGrossTotalsAndUnknown(){
        let bag=Bag(name:"Carry-on",limit:8000,tare:2000),date=Date()
        var t=TravelTrip(name:"Trip",start:date,end:date,bags:[bag])
        t.items=[PackItem(name:"Books",category:.other,quantity:2,mass:1500,essential:true,packed:true,bagID:bag.id,notes:""),PackItem(name:"Camera",category:.electronics,quantity:1,mass:nil,essential:false,packed:false,bagID:bag.id,notes:"")]
        let a=t.totals(bag);XCTAssertEqual(a.planned,5000);XCTAssertEqual(a.packed,5000);XCTAssertEqual(a.unknown,1);XCTAssertEqual(a.remaining,3000)
        t.items[0].mass=3500;XCTAssertTrue(t.totals(bag).overflow)
    }
    func testProjectedMove(){
        let a=Bag(name:"A",limit:2000,tare:100),b=Bag(name:"B",limit:4000,tare:200),d=Date()
        let p=PackItem(name:"Coat",category:.clothes,quantity:2,mass:1200,essential:true,packed:true,bagID:a.id,notes:"")
        let t=TravelTrip(name:"Move",start:d,end:d,bags:[a,b],items:[p])
        let n=t.projected(itemID:p.id,to:b.id)!
        XCTAssertEqual(n.totals(a).planned,100);XCTAssertEqual(n.totals(b).planned,2600);XCTAssertEqual(n.totals(b).packed,2600);XCTAssertEqual(t.totals(a).planned,2500)
        XCTAssertNil(t.projected(itemID:p.id,to:UUID()))
    }
    func testMassCanonical(){
        XCTAssertEqual(MassUnit.kg.parse("1.234"),1234);XCTAssertEqual(MassUnit.lb.parse("2.2"),998)
        XCTAssertEqual(MassUnit.lb.edited(MassUnit.lb.input(1234),original:1234),1234)
        XCTAssertNil(MassUnit.kg.parse("nan"));XCTAssertNil(MassUnit.kg.parse("-1"));XCTAssertNil(MassUnit.kg.parse("0",allowZero:false));XCTAssertNil(MassUnit.kg.parse("101"));XCTAssertNil(Check.name(" "))
    }
    func testTravelDatesStayStableAcrossZones() throws {
        let east=TimeZone(identifier:"Pacific/Auckland")!
        let west=TimeZone(identifier:"America/Los_Angeles")!
        var calendar=Calendar(identifier:.gregorian);calendar.timeZone=east
        let date=calendar.date(from:DateComponents(year:2027,month:1,day:1))!
        let t=TravelTrip(name:"Date stability",start:date,end:date,dateZoneID:east.identifier)
        let roundTrip=try JSONDecoder().decode(TravelTrip.self,from:JSONEncoder().encode(t))
        XCTAssertEqual(roundTrip.departureLabel(fallback:west),"Jan 1, 2027")
        XCTAssertEqual(roundTrip.returnLabel(fallback:east),"Jan 1, 2027")
        XCTAssertEqual(roundTrip.departureSortKey,"2027-01-01")
        var old=try JSONSerialization.jsonObject(with:JSONEncoder().encode(t)) as! [String:Any]
        old.removeValue(forKey:"dateZoneID")
        let legacy=try JSONDecoder().decode(TravelTrip.self,from:JSONSerialization.data(withJSONObject:old))
        XCTAssertNil(legacy.dateZoneID)
        XCTAssertEqual(legacy.departureLabel(fallback:east),"Jan 1, 2027")
    }
    func testDirectionalBounds(){
        XCTAssertEqual(MassUnit.kg.displayLower(5006),"5.00 kg")
        XCTAssertEqual(MassUnit.kg.displayUpper(2994),"3.00 kg")
        XCTAssertEqual(MassUnit.kg.displayLower(1),"0.001 kg")
        XCTAssertEqual(MassUnit.lb.displayLower(1),"0.002 lb")
        for unit in MassUnit.allCases {
            for g in [1,9,5006,2994,99999] {
                let lo=Double(unit.displayLower(g).split(separator:" ")[0])!
                let hi=Double(unit.displayUpper(g).split(separator:" ")[0])!
                XCTAssertLessThanOrEqual(lo*unit.grams,Double(g)+0.00001)
                XCTAssertGreaterThanOrEqual(hi*unit.grams,Double(g)-0.00001)
            }
        }
    }
    func testMissingArchiveAndReadError() throws {
        let dir=URL.temporaryDirectory.appending(path:UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:dir) }
        let missing=dir.appending(path:"archive.json")
        XCTAssertTrue(try TripStorage(url:missing).load().trips.isEmpty)
        try FileManager.default.createDirectory(at:missing,withIntermediateDirectories:true)
        XCTAssertThrowsError(try TripStorage(url:missing).load())
    }
    @MainActor func testCRUDTemplatesAndBadges(){
        let url=URL.temporaryDirectory.appending(path:UUID().uuidString).appending(path:"archive.json")
        defer{try? FileManager.default.removeItem(at:url.deletingLastPathComponent())}
        let store=FlightDeck(storage:TripStorage(url:url)),d=Date(),t=TravelTrip(name:"T",start:d,end:d)
        XCTAssertTrue(store.saveTrip(t))
        let a=Bag(name:"A",limit:5000,tare:100),b=Bag(name:"B",limit:8000,tare:200)
        XCTAssertTrue(store.saveBag(t.id,a));XCTAssertTrue(store.saveBag(t.id,b))
        let i=PackItem(name:"I",category:.documents,quantity:1,mass:500,essential:true,packed:false,bagID:a.id,notes:"")
        XCTAssertTrue(store.saveItem(t.id,i));XCTAssertTrue(store.toggle(t.id,i.id));XCTAssertTrue(store.move(t.id,i.id,to:b.id))
        XCTAssertTrue(store.saveTemplate(i));XCTAssertNil(store.archive.templates[0].item().bagID);XCTAssertFalse(store.archive.templates[0].item().packed)
        XCTAssertTrue(store.deleteBag(t.id,b.id));XCTAssertNil(store.trip(t.id)?.items[0].bagID)
        let r=FlightDeck(storage:TripStorage(url:url));XCTAssertTrue(r.archive.earned.contains(.firstMove));XCTAssertTrue(r.archive.earned.contains(.ready));XCTAssertEqual(r.trip(t.id)?.items[0].mass,500)
        XCTAssertTrue(r.deleteItem(t.id,i.id));XCTAssertTrue(r.deleteTrip(t.id));XCTAssertTrue(r.archive.earned.contains(.firstTrip))
    }
    @MainActor func testUnreadableArchivePreserved()throws{
        let dir=URL.temporaryDirectory.appending(path:UUID().uuidString);try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        defer{try? FileManager.default.removeItem(at:dir)}
        let file=dir.appending(path:"archive.json"),bad=Data("broken".utf8);try bad.write(to:file)
        let vm=FlightDeck(storage:TripStorage(url:file));XCTAssertFalse(vm.available);let d=Date();XCTAssertFalse(vm.saveTrip(TravelTrip(name:"New",start:d,end:d)));XCTAssertEqual(try Data(contentsOf:file),bad)
    }
}


// Privacy settings use a single fixed document and explicit known HTTPS links.
extension TravelTests {
    func testPrivacyPolicyRoutingAndBundle() throws {
        XCTAssertTrue(PrivacyPolicyDocument.permitsOnline(PrivacyPolicyDocument.online))
        XCTAssertFalse(PrivacyPolicyDocument.permitsOnline(URL(string:PrivacyPolicyDocument.online.absoluteString+"?tracking=1")))
        XCTAssertFalse(PrivacyPolicyDocument.permitsOnline(URL(string:"https://example.com/")))
        XCTAssertFalse(PrivacyPolicyDocument.permitsOnline(URL(string:PrivacyPolicyDocument.online.absoluteString.replacingOccurrences(of:"https:",with:"http:"))))
        XCTAssertTrue(PrivacyPolicyDocument.permitsExplicitExternalLink(URL(string:"https://github.com/youngkkid/ios-app-privacy-policies/issues")!))
        XCTAssertFalse(PrivacyPolicyDocument.permitsExplicitExternalLink(URL(string:"https://example.com/")!))
        let file=try XCTUnwrap(PrivacyPolicyDocument.bundled)
        let html=try String(contentsOf:file,encoding:.utf8)
        XCTAssertTrue(html.contains("Slate Wing — Privacy Policy"))
    }
}
