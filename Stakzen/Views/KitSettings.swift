import SwiftUI
struct TemplateLibrary:View{
    let tripID:UUID?
    @EnvironmentObject private var deck:FlightDeck
    @AppStorage("massUnit") private var unit:MassUnit = .kg
    @State private var deleting:UUID?
    @State private var savedName:String?
    var body:some View{
        FlightScreen{
            BoardTitle(code:"REUSE / MANIFEST",title:"Reusable items",detail:"Save any checklist item from its Actions menu. Reusing an item starts unpacked and unassigned.")
            if deck.archive.templates.isEmpty{Ticket{Text("No reusable items").font(.headline);Text("Create an item in a trip and choose Save as reusable item.").foregroundStyle(BoardPalette.secondary)}}
            ForEach(deck.archive.templates){t in
                Ticket{Text(t.name).font(.headline);Text(t.category.rawValue+" · \(t.quantity) × "+(t.mass.map{unit.display($0)} ?? "unknown")).font(.caption).foregroundStyle(BoardPalette.secondary)
                    if let tripID{Button("Add to trip"){if deck.saveItem(tripID,t.item()){savedName=t.name}}}
                    Button("Delete template",role:.destructive){deleting=t.id}.font(.subheadline)}
            }
            if let savedName{Label("\(savedName) added to trip",systemImage:"checkmark.circle.fill").foregroundStyle(BoardPalette.green)}
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Delete this reusable item?",isPresented:Binding(get:{deleting != nil},set:{if !$0{deleting=nil}}),titleVisibility:.visible){Button("Delete template",role:.destructive){if let t=deleting{_ = deck.deleteTemplate(t)};deleting=nil};Button("Cancel",role:.cancel){deleting=nil}}
    }
}
struct Achievements:View{
    @EnvironmentObject private var deck:FlightDeck
    var body:some View{
        FlightScreen{
            BoardTitle(code:"STAMP / MILESTONES",title:"Achievements",detail:"Earn stamps from actual planning and packing.")
            ForEach(Award.allCases){a in let earned=deck.archive.earned.contains(a)
                Ticket{HStack(spacing:12){Image(systemName:earned ? "seal.fill":"seal").font(.largeTitle).foregroundStyle(earned ? BoardPalette.green:BoardPalette.secondary);VStack(alignment:.leading){Text(a.title).font(.headline);Text(a.detail).font(.caption).foregroundStyle(BoardPalette.secondary);ProgressView(value:Double(deck.archive.progress(a)),total:Double(a.target)).tint(BoardPalette.progressBlue)};Text(earned ? "Earned":"\(deck.archive.progress(a))/\(a.target)").font(.caption.bold()).foregroundStyle(BoardPalette.green)}}.accessibilityElement(children:.combine).accessibilityIdentifier("award-\(a.rawValue)")
            }
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
    }
}
struct Settings:View{
    @AppStorage("massUnit") private var unit:MassUnit = .kg
    @State private var policy:PrivacyPolicyChoice?
    var body:some View{
        FlightScreen{
            BoardTitle(code:"PREFERENCES",title:"Settings",detail:"Your values stay intact.")
            Ticket{Text("Weight unit").font(.headline);Picker("Weight unit",selection:$unit){Text("Kilograms").tag(MassUnit.kg);Text("Pounds").tag(MassUnit.lb)}.pickerStyle(.segmented).accessibilityIdentifier("unit");Text("Weights are stored in grams and converted for display. Switching units does not change your saved weights.").font(.caption).foregroundStyle(BoardPalette.secondary)}
            Ticket{Text("Private, offline").font(.headline);Text("Your trips live on this device. Limits are entered by you, not fetched from airlines.").foregroundStyle(BoardPalette.secondary)}
            Ticket {
                Button { policy = .online } label: {
                    HStack { Image(systemName:"hand.raised").foregroundStyle(BoardPalette.green); Text("Privacy Policy").font(.headline); Spacer(); Image(systemName:"chevron.right").foregroundStyle(BoardPalette.green) }.frame(minHeight:44).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("privacyPolicyLink")
                Button { policy = .offline } label: { Text("Read offline").frame(minHeight:44,alignment:.leading).contentShape(Rectangle()) }.font(.subheadline).accessibilityIdentifier("privacyPolicyOffline")
                Text("The optional online page opens when selected. Read the bundled copy without internet.").font(.caption).foregroundStyle(BoardPalette.secondary)
            }
            Text("Stakzen 1.0").font(.caption.monospaced()).foregroundStyle(BoardPalette.secondary)
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
        .sheet(item:$policy){PrivacyPolicyScreen(startOnline:$0 == .online)}
    }
}
#if DEBUG
#Preview("Reusable items"){TripPreview{TemplateLibrary(tripID:$0)}}
#Preview("Achievements"){TripPreview{_ in Achievements()}}
#Preview("Settings"){Settings()}
#endif

