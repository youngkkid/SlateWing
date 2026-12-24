import SwiftUI
struct TripBoard:View{
    @EnvironmentObject private var deck:FlightDeck
    @State private var newTrip=false
    var body:some View{
        NavigationStack{
            FlightScreen{
                HStack(alignment:.top){BoardTitle(code:"SLATE / WING",title:"Departures",detail:"Your packing board");Spacer();StakzenMark().frame(width:58,height:58)}
                Ticket(light:true){
                    Text("DEPARTURE LOG").font(.caption.weight(.black).monospaced()).tracking(1)
                    Text("\(deck.archive.trips.count) trips").font(.system(.title,design:.monospaced).bold())
                    ActionButton(title:"New trip"){newTrip=true}.accessibilityIdentifier("newTrip")
                }
                if deck.archive.trips.isEmpty{Ticket{Image(systemName:"airplane.departure").font(.largeTitle).foregroundStyle(BoardPalette.green);Text("No trips yet").font(.title2.bold());Text("Create a trip to start your first packing list.").foregroundStyle(BoardPalette.secondary)}}
                ForEach(deck.archive.trips.sorted{$0.departureSortKey<$1.departureSortKey}){t in
                    NavigationLink{TripDetail(id:t.id)}label:{
                        Ticket{
                            Text(t.departureLabel()+" → "+t.returnLabel()).font(.caption.monospaced()).foregroundStyle(BoardPalette.green)
                            Text(t.name).font(.title2.bold()).foregroundStyle(BoardPalette.text)
                            Divider().overlay(BoardPalette.divider)
                            HStack{Label("\(t.bags.count) bags",systemImage:"suitcase");Spacer();Text("\(t.packedCount)/\(t.items.count) packed")}
                                .font(.subheadline).foregroundStyle(BoardPalette.secondary)
                        }
                    }.buttonStyle(.plain).accessibilityLabel("Trip: \(t.name)").accessibilityIdentifier("trip-\(t.name)")
                }
                NavigationLink{TemplateLibrary(tripID:nil)}label:{route("Reusable items","square.on.square","Save time on repeat trips")}.buttonStyle(.plain)
                NavigationLink{Achievements()}label:{route("Achievements","seal","Packing milestones")}.buttonStyle(.plain)
                NavigationLink{Settings()}label:{route("Settings","slider.horizontal.3","Weight units")}.buttonStyle(.plain)
            }.navigationTitle("").toolbar(.hidden,for:.navigationBar)
                .sheet(isPresented:$newTrip){TripEditor(id:nil)}
        }
    }
}
func route(_ name:String,_ icon:String,_ sub:String)->some View{
    Ticket{HStack(spacing:14){Image(systemName:icon).font(.title2).foregroundStyle(BoardPalette.green);VStack(alignment:.leading){Text(name).font(.headline).foregroundStyle(BoardPalette.text);Text(sub).font(.caption).foregroundStyle(BoardPalette.secondary)};Spacer();Image(systemName:"chevron.right").foregroundStyle(BoardPalette.green)}}.accessibilityElement(children:.combine)
}
struct TripEditor:View{
    let id:UUID?
    @EnvironmentObject private var deck:FlightDeck
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focus:Bool
    @State private var name=""
    @State private var start=Calendar.current.startOfDay(for:Date())
    @State private var end=Calendar.current.startOfDay(for:Date())
    @State private var zoneID=TimeZone.current.identifier
    private var zone:TimeZone { TimeZone(identifier:zoneID) ?? .current }
    @State private var notes=""
    @State private var error:String?
    @State private var discard=false
    var body:some View{
        NavigationStack{
            FlightScreen{
                BoardTitle(code:"DEPARTURE / DETAILS",title:id == nil ? "New trip":"Edit trip",detail:"Use travel dates and optional packing notes.")
                Ticket{Text("Trip name").font(.headline);TextField("Trip name",text:$name).textFieldStyle(.roundedBorder).focused($focus).accessibilityIdentifier("tripName")}
                Ticket{DatePicker("Depart",selection:$start,displayedComponents:.date).environment(\.timeZone,zone);DatePicker("Return",selection:$end,displayedComponents:.date).environment(\.timeZone,zone)}
                Ticket{Text("Notes").font(.headline);TextField("Optional notes",text:$notes,axis:.vertical).lineLimit(2...5).textFieldStyle(.roundedBorder).focused($focus)}
                ActionButton(title:"Save trip"){save()}
            }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
                .toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){discard=true}};ToolbarItem(placement:.confirmationAction){Button("Save"){save()}.accessibilityIdentifier("tripSave")}}
                .interactiveDismissDisabled()
                .confirmationDialog("Discard unsaved changes?",isPresented:$discard,titleVisibility:.visible){Button("Discard",role:.destructive){dismiss()};Button("Keep editing",role:.cancel){}}
                .alert("Check trip",isPresented:Binding(get:{error != nil},set:{if !$0{error=nil}})){Button("OK",role:.cancel){}}message:{Text(error ?? "")}
                .onAppear{if let id,let t=deck.trip(id){name=t.name;start=t.start;end=t.end;notes=t.notes;zoneID=t.dateZone().identifier}}
        }
    }
    func save(){
        guard let n=Check.name(name)else{error="Enter a trip name from 1 to 72 characters.";return}
        var calendar=Calendar(identifier:.gregorian);calendar.timeZone=zone
        let s=calendar.startOfDay(for:start),e=calendar.startOfDay(for:end)
        guard s<=e else{error="Return must be on or after departure.";return}
        guard notes.count<=2000 else{error="Notes must be 2000 characters or fewer.";return}
        var t=id.flatMap{deck.trip($0)} ?? TravelTrip(name:n,start:s,end:e)
        t.name=n;t.start=s;t.end=e;t.notes=notes;t.dateZoneID=zoneID
        if deck.saveTrip(t){dismiss()}
    }
}
struct TripDetail:View{
    let id:UUID
    @EnvironmentObject private var deck:FlightDeck
    @Environment(\.dismiss) private var dismiss
    @State private var edit=false
    @State private var delete=false
    var body:some View{
        Group{if let t=deck.trip(id){
            FlightScreen{
                BoardTitle(code:"BOARDING / \(t.departureLabel())",title:t.name,detail:"Return \(t.returnLabel())")
                Ticket(light:true){
                    Text("PACKING STATUS").font(.caption.bold().monospaced())
                    Text("\(t.packedCount) / \(t.items.count)").font(.system(.largeTitle,design:.monospaced).bold())
                    Text("item rows packed · \(t.essentialRemaining) essentials left")
                    if !t.notes.isEmpty{Text(t.notes).font(.subheadline)}
                }
                if t.unknownCount>0 || t.unassignedCount>0{Ticket{Label("Review packing",systemImage:"exclamationmark.triangle.fill").foregroundStyle(BoardPalette.warning);Text("\(t.unknownCount) units have unknown weight. \(t.unassignedCount) item rows have no bag.").font(.subheadline)}}
                NavigationLink{Checklist(id:id)}label:{route("Checklist","checklist","Create and check off items")}.buttonStyle(.plain)
                NavigationLink{BagsScreen(id:id)}label:{route("Bags & limits","suitcase.rolling","\(t.bags.count) bags · your own limits")}.buttonStyle(.plain)
                NavigationLink{MovePlanner(id:id)}label:{route("Balance load","arrow.left.arrow.right","Compare before and after a move")}.buttonStyle(.plain)
                NavigationLink{TemplateLibrary(tripID:id)}label:{route("Reusable items","square.on.square","Add saved items to this trip")}.buttonStyle(.plain)
                Button("Edit trip"){edit=true}.font(.headline)
                Button("Delete trip",role:.destructive){delete=true}
            }
        }else{FlightScreen{Text("Trip unavailable.")}}}
        .navigationTitle("").navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented:$edit){TripEditor(id:id)}
        .confirmationDialog("Delete this trip, its bags and items?",isPresented:$delete,titleVisibility:.visible){Button("Delete trip",role:.destructive){if deck.deleteTrip(id){dismiss()}};Button("Cancel",role:.cancel){}}
    }
}
#if DEBUG
#Preview("Departures"){TripPreview{_ in TripBoard()}}
#Preview("Trip detail"){TripPreview{TripDetail(id:$0)}}
#Preview("Trip editor"){TripPreview{_ in TripEditor(id:nil)}}
#endif

