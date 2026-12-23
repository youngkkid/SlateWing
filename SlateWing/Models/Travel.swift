import Foundation

enum MassUnit:String,Codable,CaseIterable,Identifiable {
    case kg,lb
    var id:String { rawValue }
    var grams:Double { self == .kg ? 1000 : 453.59237 }
    func display(_ mass:Int)->String {
        let v=Double(mass)/grams
        return String(format:"%.2f",locale:Locale(identifier:"en_US_POSIX"),v)+" "+rawValue
    }
    // Directional rendering: unknown totals are lower bounds; remaining is an upper bound.
    // Avoid claiming at least 0.00 for a real positive gram-level overflow.
    func displayLower(_ mass:Int)->String {
        let v=Double(mass)/grams
        let hundredths=(v*100).rounded(.down)/100
        if mass>0 && hundredths==0 {
            let thousandths=(v*1000).rounded(.down)/1000
            return String(format:"%.3f",locale:Locale(identifier:"en_US_POSIX"),thousandths)+" "+rawValue
        }
        return String(format:"%.2f",locale:Locale(identifier:"en_US_POSIX"),hundredths)+" "+rawValue
    }
    func displayUpper(_ mass:Int)->String {
        let rounded=((Double(mass)/grams)*100).rounded(.up)/100
        return String(format:"%.2f",locale:Locale(identifier:"en_US_POSIX"),rounded)+" "+rawValue
    }
    func input(_ mass:Int)->String { String(format:"%.4f",locale:Locale(identifier:"en_US_POSIX"),Double(mass)/grams) }
    func parse(_ text:String,allowZero:Bool=true)->Int? {
        let t=text.trimmingCharacters(in:.whitespacesAndNewlines).replacingOccurrences(of:",",with:".")
        guard !t.isEmpty,let n=Double(t),n.isFinite,n>=0,n<=100000/grams else{return nil}
        let g=Int((n*grams).rounded());return allowZero || g>0 ? g:nil
    }
    func edited(_ text:String,original:Int?,allowZero:Bool=true)->Int? {
        if let original,text==input(original){ return allowZero || original>0 ? original:nil }
        return parse(text,allowZero:allowZero)
    }
}
enum PackCategory:String,Codable,CaseIterable,Identifiable {
    case clothes="Clothes",toiletries="Toiletries",electronics="Electronics",documents="Documents",comfort="Comfort",other="Other"
    var id:String{rawValue}
    var icon:String{
        switch self{case .clothes:"tshirt";case .toiletries:"drop";case .electronics:"bolt";case .documents:"doc.text";case .comfort:"moon";case .other:"shippingbox"}
    }
}
struct Bag: Codable,Identifiable,Equatable {
    var id=UUID();var name:String;var limit:Int;var tare:Int
    var valid:Bool { Check.name(name) != nil && (1...100000).contains(limit) && (0...100000).contains(tare) }
}
struct PackItem: Codable,Identifiable,Equatable {
    var id=UUID();var name:String;var category:PackCategory;var quantity:Int;var mass:Int?;var essential:Bool;var packed:Bool;var bagID:UUID?;var notes:String
    var knownTotal:Int { (mass ?? 0)*quantity }
    var valid:Bool{ Check.name(name) != nil && (1...99).contains(quantity) && (mass.map{(0...100000).contains($0)} ?? true) && notes.count<=1000}
}
struct Template: Codable,Identifiable,Equatable {
    var id=UUID();var name:String;var category:PackCategory;var quantity:Int;var mass:Int?;var essential:Bool;var notes:String
    init(item:PackItem){name=item.name;category=item.category;quantity=item.quantity;mass=item.mass;essential=item.essential;notes=item.notes}
    func item()->PackItem{PackItem(name:name,category:category,quantity:quantity,mass:mass,essential:essential,packed:false,bagID:nil,notes:notes)}
}
struct TravelTrip:Codable,Identifiable,Equatable {
    var id=UUID();var name:String;var start:Date;var end:Date;var notes:String="";var bags:[Bag]=[];var items:[PackItem]=[]
    // Capture calendar timezone used when entering these date-only travel days.
    // Older pre-release archives lacking this optional key fall back to their current zone until edited.
    var dateZoneID:String?=nil
    func dateZone(fallback:TimeZone = .current)->TimeZone{dateZoneID.flatMap(TimeZone.init(identifier:)) ?? fallback}
    func departureLabel(fallback:TimeZone = .current)->String{Check.date(start,zone:dateZone(fallback:fallback))}
    func returnLabel(fallback:TimeZone = .current)->String{Check.date(end,zone:dateZone(fallback:fallback))}
    var departureSortKey:String{let f=DateFormatter();f.locale=Locale(identifier:"en_US_POSIX");f.timeZone=dateZone();f.dateFormat="yyyy-MM-dd";return f.string(from:start)}

    var packedCount:Int {items.filter(\.packed).count}
    var allPacked:Bool {!items.isEmpty && packedCount==items.count}
    var essentialRemaining:Int {items.filter{$0.essential && !$0.packed}.count}
    var unknownCount:Int {items.filter{$0.mass==nil}.reduce(0){$0+$1.quantity}}
    var unassignedCount:Int {items.filter{$0.bagID==nil}.count}
    var valid:Bool {
        Check.name(name) != nil && start<=end && (dateZoneID.map{TimeZone(identifier:$0) != nil} ?? true) && notes.count<=2000 && bags.allSatisfy(\.valid) && items.allSatisfy(\.valid) && Set(bags.map(\.id)).count==bags.count && Set(items.map(\.id)).count==items.count && items.allSatisfy { i in i.bagID.map{ id in bags.contains{$0.id==id}} ?? true }
    }
    func totals(_ bag:Bag)->BagTotals{
        let here=items.filter{$0.bagID==bag.id}
        return BagTotals(planned:bag.tare+here.reduce(0){$0+$1.knownTotal},packed:bag.tare+here.filter(\.packed).reduce(0){$0+$1.knownTotal},unknown:here.filter{$0.mass==nil}.reduce(0){$0+$1.quantity},unknownPacked:here.filter{$0.packed && $0.mass==nil}.reduce(0){$0+$1.quantity},limit:bag.limit)
    }
    func projected(itemID:UUID,to bagID:UUID?)->TravelTrip?{
        guard let i=items.firstIndex(where:{$0.id==itemID}),bagID.map({id in bags.contains{$0.id==id}}) ?? true else{return nil}
        var copy=self;copy.items[i].bagID=bagID;return copy
    }
}
struct BagTotals:Equatable {
    let planned:Int;let packed:Int;let unknown:Int;let unknownPacked:Int;let limit:Int
    var remaining:Int{limit-planned}
    var overflow:Bool{remaining<0}
}
enum Award:String,CaseIterable,Codable,Identifiable{
    case firstTrip,firstBag,firstItem,fivePacked,firstMove,ready
    var id:String{rawValue}
    var title:String{switch self{case .firstTrip:"First departure";case .firstBag:"Bag tag";case .firstItem:"Packing list";case .fivePacked:"Five packed";case .firstMove:"Load shift";case .ready:"Ready to go"}}
    var detail:String{switch self{case .firstTrip:"Create a trip";case .firstBag:"Add a bag";case .firstItem:"Add an item";case .fivePacked:"Pack five distinct item rows";case .firstMove:"Apply a changed bag assignment";case .ready:"Pack every item in a nonempty trip"}}
    var target:Int{self == .fivePacked ? 5:1}
}
struct TravelArchive:Codable,Equatable{
    var trips:[TravelTrip]=[];var templates:[Template]=[];var earned:Set<Award>=[];var moves=0
    var valid:Bool{trips.allSatisfy(\.valid) && templates.allSatisfy{$0.item().valid} && Set(trips.map(\.id)).count==trips.count && Set(templates.map(\.id)).count==templates.count && moves>=0}
    func progress(_ badge:Award)->Int{
        if earned.contains(badge){return badge.target}
        let v:Int
        switch badge{case .firstTrip:v=trips.count;case .firstBag:v=trips.reduce(0){$0+$1.bags.count};case .firstItem:v=trips.reduce(0){$0+$1.items.count};case .fivePacked:v=trips.reduce(0){$0+$1.packedCount};case .firstMove:v=moves;case .ready:v=trips.filter(\.allPacked).count}
        return min(v,badge.target)
    }
    mutating func award(){for b in Award.allCases where progress(b)>=b.target{earned.insert(b)}}
}
enum Check{
    static func name(_ s:String)->String?{let n=s.trimmingCharacters(in:.whitespacesAndNewlines);return (1...72).contains(n.count) ? n:nil}
    static func date(_ dt:Date,zone:TimeZone)->String{let f=DateFormatter();f.locale=Locale(identifier:"en_US");f.calendar=Calendar(identifier:.gregorian);f.timeZone=zone;f.dateFormat="MMM d, yyyy";return f.string(from:dt)}
}

