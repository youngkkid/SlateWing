import SwiftUI
enum Wing{
    static let night=Color(hex:0x111C28),slate=Color(hex:0x243546),line=Color(hex:0x45596A),lime=Color(hex:0xD5F45B),stone=Color(hex:0xF2F1E8),dim=Color(hex:0xBAC6D0),ink=Color(hex:0x17222F),red=Color(hex:0xFF9A8B)
}
extension Color{init(hex:UInt32){self.init(red:Double((hex>>16)&255)/255,green:Double((hex>>8)&255)/255,blue:Double(hex&255)/255)}}
struct WingMark:View{
    var body:some View{ZStack{RoundedRectangle(cornerRadius:20).fill(Wing.lime);Image(systemName:"suitcase.rolling.fill").font(.system(size:47,weight:.bold)).foregroundStyle(Wing.ink).offset(x:-4,y:3);Image(systemName:"paperplane.fill").font(.system(size:25,weight:.bold)).foregroundStyle(Wing.ink).offset(x:20,y:-22)}.accessibilityHidden(true)}
}
struct FlightScreen<Content:View>:View{
    @ViewBuilder var content:Content
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:18){content}.frame(maxWidth:580,alignment:.leading).padding(20).frame(maxWidth:.infinity)}.scrollDismissesKeyboard(.interactively).background(Wing.night).foregroundStyle(Wing.stone)}
}
struct BoardTitle:View{
    let code:String;let title:String;let detail:String
    var body:some View{VStack(alignment:.leading,spacing:8){Text(code).font(.caption.weight(.black).monospaced()).tracking(1).foregroundStyle(Wing.lime);Text(title).font(.system(.largeTitle,design:.monospaced).weight(.bold)).fixedSize(horizontal:false,vertical:true);Text(detail).font(.subheadline).foregroundStyle(Wing.dim).fixedSize(horizontal:false,vertical:true)}}
}
struct Ticket<Content:View>:View{
    var light=false
    @ViewBuilder var content:Content
    var body:some View{VStack(alignment:.leading,spacing:12){content}.padding(16).frame(maxWidth:.infinity,alignment:.leading).background(light ? Wing.stone:Wing.slate,in:RoundedRectangle(cornerRadius:14)).foregroundStyle(light ? Wing.ink:Wing.stone).overlay(RoundedRectangle(cornerRadius:14).strokeBorder(light ? Wing.stone:Wing.line,lineWidth:1))}
}
struct ActionButton:View{
    let title:String;let action:()->Void
    var body:some View{Button(action:action){Text(title).font(.headline.weight(.bold)).multilineTextAlignment(.center).foregroundStyle(Wing.ink).frame(maxWidth:.infinity,minHeight:48).padding(.horizontal,8).background(Wing.lime,in:RoundedRectangle(cornerRadius:8))}.buttonStyle(.plain)}
}
struct WeightMeter:View{
    let totals:BagTotals
    @AppStorage("massUnit") private var unit:MassUnit = .kg
    var body:some View{
        VStack(alignment:.leading,spacing:8){
            HStack(alignment:.firstTextBaseline){Text(totals.unknown>0 ? "≥ "+unit.displayLower(totals.planned):unit.display(totals.planned)).font(.system(.title2,design:.monospaced).bold());Spacer();Text("of "+unit.display(totals.limit)).font(.caption.monospaced()).foregroundStyle(Wing.dim)}
            ProgressView(value:min(1,Double(totals.planned)/Double(totals.limit))).tint(totals.overflow ? Wing.red:Wing.lime)
            Text("Packed gross: "+(totals.unknownPacked>0 ? "≥ "+unit.displayLower(totals.packed):unit.display(totals.packed))).font(.subheadline)
            if totals.overflow{Label("Over by at least "+unit.displayLower(-totals.remaining),systemImage:"exclamationmark.triangle.fill").foregroundStyle(Wing.red).font(.subheadline.bold())}
            else if totals.unknown>0{Text("At most "+unit.displayUpper(totals.remaining)+" remaining").foregroundStyle(Wing.dim).font(.subheadline)}
            else{Text(unit.display(totals.remaining)+" remaining").foregroundStyle(Wing.lime).font(.subheadline.bold())}
            if totals.unknown>0{Text("\(totals.unknown) units without a weight. Limit not confirmed.").font(.caption).foregroundStyle(Wing.red)}
        }.accessibilityElement(children:.combine)
    }
}
struct WelcomeBoard:View{
    @State private var page=0
    @Environment(\.accessibilityReduceMotion) private var reduced
    var enter:(Bool)->Void
    var body:some View{
        FlightScreen{
            WingMark().frame(width:94,height:94).padding(.top,30)
            BoardTitle(code:page==0 ? "BOARD 01 / PLAN":"BOARD 02 / BALANCE",title:page==0 ? "Leave room to breathe.":"Know your load.",detail:page==0 ? "Create a trip, add your own bag limits and list the things you need.":"See gross packed and planned weight, find missing weights, and move items before you leave. No airline limits are assumed.")
            if page==0{ActionButton(title:"Continue"){if reduced{page=1}else{withAnimation(.easeInOut(duration:0.2)){page=1}}}}
            else{ActionButton(title:"Open departures"){enter(false)}
                #if DEBUG
                Button("Explore sample trip"){enter(true)}.font(.headline)
                #endif
                Button("Back"){page=0}}
        }
    }
}
#Preview{WelcomeBoard{_ in}}
#Preview{Ticket{WeightMeter(totals:BagTotals(planned:6500,packed:4200,unknown:1,unknownPacked:0,limit:8000))}}
#if DEBUG
struct TripPreview<Content:View>:View{
    @StateObject private var deck:FlightDeck
    let id:UUID;let content:(UUID)->Content
    init(@ViewBuilder content:@escaping(UUID)->Content){
        let d=FlightDeck(storage:TripStorage(url:URL.temporaryDirectory.appending(path:"SlatePreview-"+UUID().uuidString).appending(path:"archive.json")));_=d.sample();_deck=StateObject(wrappedValue:d);id=d.archive.trips.first?.id ?? UUID();self.content=content
    }
    var body:some View{NavigationStack{content(id)}.environmentObject(deck).preferredColorScheme(.dark)}
}
#endif

