import SwiftUI
@main struct StakzenApp:App{
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var deck=FlightDeck()
    var body:some Scene{
        WindowGroup{LaunchBoard().environmentObject(deck).environment(\.locale,Locale(identifier:"en_US")).preferredColorScheme(.dark).tint(BoardPalette.green)
            .alert("Storage",isPresented:Binding(get:{deck.error != nil},set:{if !$0{deck.error=nil}})){Button("OK",role:.cancel){deck.error=nil}}message:{Text(deck.error ?? "")}}
    }
}
struct LaunchBoard:View{
    @AppStorage("onboarded") private var onboarded=false
    @EnvironmentObject private var deck:FlightDeck
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var splash=true
    @State private var awake=false
    var body:some View{
        Group{
            if splash{
                ZStack{BoardPalette.background.ignoresSafeArea();VStack(spacing:18){StakzenMark().frame(width:100,height:100).rotationEffect(.degrees(awake ? 0:-12)).scaleEffect(awake ? 1:0.8);Text("Stakzen").font(.system(.largeTitle,design:.monospaced).weight(.bold));Text("PACK / WEIGH / GO").kerning(2).font(.caption.bold()).foregroundStyle(BoardPalette.green)}}
                    .task{if reduced{awake=true}else{withAnimation(.spring(duration:0.55)){awake=true}};try? await Task.sleep(for:.milliseconds(reduced ? 100:650));splash=false}
            }else if !onboarded{
                WelcomeBoard{demo in
                    #if DEBUG
                    if demo && !deck.sample(){return}
                    #endif
                    onboarded=true
                }
            }else{TripBoard()}
        }
    }
}

