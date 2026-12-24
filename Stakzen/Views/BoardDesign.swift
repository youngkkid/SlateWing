import SwiftUI
enum BoardPalette {
    static let background = Color(hex: StakzenMonogram.background)
    static let green = Color(hex: StakzenMonogram.green)
    static let progressBlue = Color(hex: 0x57A2F5)
    static let panel = Color(hex: 0x243B4B)
    static let divider = Color(hex: 0x4D6879)
    static let text = Color(hex: 0xF2F7FB)
    static let secondary = Color(hex: 0xB9CAD7)
    static let warning = Color(hex: 0xFFAD9D)
}
extension Color{init(hex:UInt32){self.init(red:Double((hex>>16)&255)/255,green:Double((hex>>8)&255)/255,blue:Double(hex&255)/255)}}
enum StakzenMonogram {
    static let background: UInt32 = 0x1A2C38
    static let green: UInt32 = 0x00E701
    static let blue: UInt32 = 0x1475E1

    static func draw(_ fill: (CGPath, UInt32) -> Void) {
        let upper = CGMutablePath()
        upper.move(to: CGPoint(x: 77, y: 29))
        upper.addLine(to: CGPoint(x: 67, y: 39))
        upper.addCurve(to: CGPoint(x: 48, y: 29), control1: CGPoint(x: 62, y: 32), control2: CGPoint(x: 56, y: 29))
        upper.addCurve(to: CGPoint(x: 34, y: 36), control1: CGPoint(x: 39, y: 29), control2: CGPoint(x: 34, y: 32))
        upper.addCurve(to: CGPoint(x: 48, y: 45), control1: CGPoint(x: 34, y: 41), control2: CGPoint(x: 39, y: 43))
        upper.addLine(to: CGPoint(x: 60, y: 48))
        upper.addLine(to: CGPoint(x: 49, y: 60))
        upper.addLine(to: CGPoint(x: 41, y: 58))
        upper.addCurve(to: CGPoint(x: 20, y: 37), control1: CGPoint(x: 27, y: 55), control2: CGPoint(x: 20, y: 48))
        upper.addCurve(to: CGPoint(x: 48, y: 15), control1: CGPoint(x: 20, y: 24), control2: CGPoint(x: 32, y: 15))
        upper.addCurve(to: CGPoint(x: 77, y: 29), control1: CGPoint(x: 60, y: 15), control2: CGPoint(x: 71, y: 20))
        upper.closeSubpath()

        let lower = CGMutablePath()
        lower.move(to: CGPoint(x: 64, y: 49))
        lower.addCurve(to: CGPoint(x: 81, y: 69), control1: CGPoint(x: 76, y: 53), control2: CGPoint(x: 81, y: 60))
        lower.addCurve(to: CGPoint(x: 51, y: 91), control1: CGPoint(x: 81, y: 82), control2: CGPoint(x: 69, y: 91))
        lower.addCurve(to: CGPoint(x: 19, y: 78), control1: CGPoint(x: 39, y: 91), control2: CGPoint(x: 27, y: 86))
        lower.addLine(to: CGPoint(x: 30, y: 68))
        lower.addCurve(to: CGPoint(x: 51, y: 77), control1: CGPoint(x: 35, y: 74), control2: CGPoint(x: 43, y: 77))
        lower.addCurve(to: CGPoint(x: 67, y: 70), control1: CGPoint(x: 60, y: 77), control2: CGPoint(x: 67, y: 74))
        lower.addCurve(to: CGPoint(x: 54, y: 61), control1: CGPoint(x: 67, y: 65), control2: CGPoint(x: 62, y: 63))
        lower.closeSubpath()

        var center = CGAffineTransform(translationX: 0, y: -3)
        fill(upper.copy(using: &center) ?? upper, green)
        fill(lower.copy(using: &center) ?? lower, blue)
    }
}

struct StakzenMark: View {
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 100
            let transform = CGAffineTransform(
                a: scale, b: 0, c: 0, d: scale,
                tx: (size.width - 100 * scale) / 2,
                ty: (size.height - 100 * scale) / 2
            )
            StakzenMonogram.draw { path, color in
                context.fill(Path(path).applying(transform), with: .color(Color(hex: color)))
            }
        }
        .accessibilityHidden(true)
    }
}
struct FlightScreen<Content:View>:View{
    @ViewBuilder var content:Content
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:18){content}.frame(maxWidth:580,alignment:.leading).padding(20).frame(maxWidth:.infinity)}.scrollDismissesKeyboard(.interactively).background(BoardPalette.background).foregroundStyle(BoardPalette.text)}
}
struct BoardTitle:View{
    let code:String;let title:String;let detail:String
    var body:some View{VStack(alignment:.leading,spacing:8){Text(code).font(.caption.weight(.black).monospaced()).tracking(1).foregroundStyle(BoardPalette.green);Text(title).font(.system(.largeTitle,design:.monospaced).weight(.bold)).fixedSize(horizontal:false,vertical:true);Text(detail).font(.subheadline).foregroundStyle(BoardPalette.secondary).fixedSize(horizontal:false,vertical:true)}}
}
struct Ticket<Content:View>:View{
    var light=false
    @ViewBuilder var content:Content
    var body:some View{VStack(alignment:.leading,spacing:12){content}.padding(16).frame(maxWidth:.infinity,alignment:.leading).background(light ? BoardPalette.text:BoardPalette.panel,in:RoundedRectangle(cornerRadius:14)).foregroundStyle(light ? BoardPalette.background:BoardPalette.text).overlay(RoundedRectangle(cornerRadius:14).strokeBorder(light ? BoardPalette.text:BoardPalette.divider,lineWidth:1))}
}
struct ActionButton:View{
    let title:String;let action:()->Void
    var body:some View{Button(action:action){Text(title).font(.headline.weight(.bold)).multilineTextAlignment(.center).foregroundStyle(BoardPalette.background).frame(maxWidth:.infinity,minHeight:48).padding(.horizontal,8).background(BoardPalette.green,in:RoundedRectangle(cornerRadius:8))}.buttonStyle(.plain)}
}
struct WeightMeter:View{
    let totals:BagTotals
    @AppStorage("massUnit") private var unit:MassUnit = .kg
    var body:some View{
        VStack(alignment:.leading,spacing:8){
            HStack(alignment:.firstTextBaseline){Text(totals.unknown>0 ? "≥ "+unit.displayLower(totals.planned):unit.display(totals.planned)).font(.system(.title2,design:.monospaced).bold());Spacer();Text("of "+unit.display(totals.limit)).font(.caption.monospaced()).foregroundStyle(BoardPalette.secondary)}
            ProgressView(value:min(1,Double(totals.planned)/Double(totals.limit))).tint(totals.overflow ? BoardPalette.warning:BoardPalette.progressBlue)
            Text("Packed gross: "+(totals.unknownPacked>0 ? "≥ "+unit.displayLower(totals.packed):unit.display(totals.packed))).font(.subheadline)
            if totals.overflow{Label("Over by at least "+unit.displayLower(-totals.remaining),systemImage:"exclamationmark.triangle.fill").foregroundStyle(BoardPalette.warning).font(.subheadline.bold())}
            else if totals.unknown>0{Text("At most "+unit.displayUpper(totals.remaining)+" remaining").foregroundStyle(BoardPalette.secondary).font(.subheadline)}
            else{Text(unit.display(totals.remaining)+" remaining").foregroundStyle(BoardPalette.green).font(.subheadline.bold())}
            if totals.unknown>0{Text("\(totals.unknown) units without a weight. Limit not confirmed.").font(.caption).foregroundStyle(BoardPalette.warning)}
        }.accessibilityElement(children:.combine)
    }
}
struct WelcomeBoard:View{
    @State private var page=0
    @Environment(\.accessibilityReduceMotion) private var reduced
    var enter:(Bool)->Void
    var body:some View{
        FlightScreen{
            StakzenMark().frame(width:94,height:94).padding(.top,30)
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
        let d=FlightDeck(storage:TripStorage(url:URL.temporaryDirectory.appending(path:"StakzenPreview-"+UUID().uuidString).appending(path:"archive.json")));_=d.sample();_deck=StateObject(wrappedValue:d);id=d.archive.trips.first?.id ?? UUID();self.content=content
    }
    var body:some View{NavigationStack{content(id)}.environmentObject(deck).preferredColorScheme(.dark)}
}
#endif
