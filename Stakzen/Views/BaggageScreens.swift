import SwiftUI
struct BagsScreen:View{
    let id:UUID
    @EnvironmentObject private var deck:FlightDeck
    @State private var edit:BagEdit?
    @State private var deleting:UUID?
    var body:some View{
        FlightScreen{
            BoardTitle(code:"LOAD / MEASURE",title:"Bags & limits",detail:"Set your own limits and empty bag weights. No airline rules are inferred.")
            ActionButton(title:"Add bag"){edit=BagEdit(value:nil)}.accessibilityIdentifier("addBag")
            if let t=deck.trip(id){
                if t.bags.isEmpty{Ticket{Text("No bags yet").font(.headline);Text("Add a bag with its tare and limit.").foregroundStyle(BoardPalette.secondary)}}
                ForEach(t.bags){bag in
                    Ticket{
                        HStack{Image(systemName:"suitcase.rolling.fill").foregroundStyle(BoardPalette.green);Text(bag.name).font(.title2.bold());Spacer()}
                        WeightMeter(totals:t.totals(bag)).accessibilityIdentifier("weight-\(bag.name)")
                        HStack{Button("Edit bag"){edit=BagEdit(value:bag)};Spacer();Button("Delete bag",role:.destructive){deleting=bag.id}}.font(.subheadline)
                    }
                }
            }
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
        .sheet(item:$edit){BagEditor(tripID:id,original:$0.value)}
        .confirmationDialog("Delete this bag? Its items will become unassigned.",isPresented:Binding(get:{deleting != nil},set:{if !$0{deleting=nil}}),titleVisibility:.visible){Button("Delete bag",role:.destructive){if let b=deleting{_ = deck.deleteBag(id,b)};deleting=nil};Button("Cancel",role:.cancel){deleting=nil}}
    }
}
struct BagEdit:Identifiable{let id=UUID();let value:Bag?}
struct BagEditor:View{
    let tripID:UUID;let original:Bag?
    @EnvironmentObject private var deck:FlightDeck
    @Environment(\.dismiss) private var dismiss
    @AppStorage("massUnit") private var unit:MassUnit = .kg
    @FocusState private var focus:Bool
    @State private var name=""
    @State private var limit=""
    @State private var tare=""
    @State private var error:String?
    @State private var discard=false
    var body:some View{
        NavigationStack{
            FlightScreen{
                BoardTitle(code:"BAG TAG",title:original == nil ? "New bag":"Edit bag",detail:"Enter the limit you choose and the weight of the empty bag in \(unit.rawValue).")
                Ticket{Text("Bag name").font(.headline);TextField("Bag name",text:$name).textFieldStyle(.roundedBorder).focused($focus).accessibilityIdentifier("bagName")}
                Ticket{Text("Limit (\(unit.rawValue))").font(.headline);TextField("Limit",text:$limit).keyboardType(.decimalPad).textFieldStyle(.roundedBorder).focused($focus).accessibilityIdentifier("bagLimit");Text("Empty weight (\(unit.rawValue))").font(.headline);TextField("Tare",text:$tare).keyboardType(.decimalPad).textFieldStyle(.roundedBorder).focused($focus).accessibilityIdentifier("bagTare");if focus{Button("Done typing"){focus=false}}}
                ActionButton(title:"Save bag"){save()}
            }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
                .toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){discard=true}};ToolbarItem(placement:.confirmationAction){Button("Save"){save()}.accessibilityIdentifier("bagSave")}}
                .interactiveDismissDisabled()
                .confirmationDialog("Discard unsaved changes?",isPresented:$discard,titleVisibility:.visible){Button("Discard",role:.destructive){dismiss()};Button("Keep editing",role:.cancel){}}
                .alert("Check bag",isPresented:Binding(get:{error != nil},set:{if !$0{error=nil}})){Button("OK",role:.cancel){}}message:{Text(error ?? "")}
                .onAppear{if let b=original{name=b.name;limit=unit.input(b.limit);tare=unit.input(b.tare)}else{limit="";tare="0"}}
        }
    }
    func save(){
        guard let n=Check.name(name)else{error="Enter a bag name from 1 to 72 characters.";return}
        guard let l=unit.edited(limit,original:original?.limit,allowZero:false),let t=unit.edited(tare,original:original?.tare)else{error="Limit must be greater than zero. Limit and empty weight must be valid numbers no greater than "+unit.display(100000)+".";return}
        var bag=original ?? Bag(name:n,limit:l,tare:t);bag.name=n;bag.limit=l;bag.tare=t
        if deck.saveBag(tripID,bag){dismiss()}
    }
}
struct MovePlanner:View{
    let id:UUID
    @EnvironmentObject private var deck:FlightDeck
    @AppStorage("massUnit") private var unit:MassUnit = .kg
    @State private var item:UUID?
    @State private var into:UUID?
    @State private var applied=false
    @Environment(\.accessibilityReduceMotion) private var reduced
    var body:some View{
        FlightScreen{
            BoardTitle(code:"WHAT IF / REBALANCE",title:"Balance load",detail:"Choose an item row and compare the gross planned weight before applying a move.")
            if let t=deck.trip(id){
                if t.items.isEmpty || t.bags.isEmpty{Ticket{Text("Add at least one item and one bag first.").foregroundStyle(BoardPalette.secondary)}}
                else{
                    Ticket{
                        Picker("Item",selection:$item){Text("Choose item").tag(UUID?.none);ForEach(t.items){i in Text(i.name).tag(Optional(i.id))}}.accessibilityIdentifier("moveItem")
                        Picker("Move into",selection:$into){Text("Unassigned").tag(UUID?.none);ForEach(t.bags){b in Text(b.name).tag(Optional(b.id))}}.accessibilityIdentifier("moveDestination")
                    }
                    if let item,let original=t.items.first(where:{$0.id==item}),let projected=t.projected(itemID:item,to:into){
                        if original.mass==nil{Ticket{Text("Unknown item weight: projected totals are lower bounds.").foregroundStyle(BoardPalette.warning)}}
                        ForEach(t.bags){bag in
                            let before=t.totals(bag),after=projected.totals(bag)
                            Ticket{
                                Text(bag.name).font(.headline)
                                HStack{Text(before.unknown>0 ? "≥ "+unit.displayLower(before.planned):unit.display(before.planned));Image(systemName:"arrow.right");Text(after.unknown>0 ? "≥ "+unit.displayLower(after.planned):unit.display(after.planned)).foregroundStyle(after.overflow ? BoardPalette.warning:BoardPalette.green).fontWeight(.bold)}.font(.system(.body,design:.monospaced))
                                if after.overflow{Text("Projected over by at least "+unit.displayLower(-after.remaining)).font(.caption.bold()).foregroundStyle(BoardPalette.warning)}
                                else if after.unknown>0{Text("At most "+unit.displayUpper(after.remaining)+" remaining; unknown mass").font(.caption).foregroundStyle(BoardPalette.secondary)}
                                else{Text(unit.display(after.remaining)+" remaining").font(.caption).foregroundStyle(BoardPalette.secondary)}
                            }
                        }
                        if original.bagID != into{ActionButton(title:"Apply move"){let run={if deck.move(id,item,to:into){applied=true}};if reduced{run()}else{withAnimation(.easeInOut(duration:0.2)){run()}}}.accessibilityIdentifier("applyMove")}
                        else{Text("Choose a different destination to change the load.").font(.subheadline).foregroundStyle(BoardPalette.secondary)}
                    }
                    if applied{Label("Move saved",systemImage:"checkmark.circle.fill").foregroundStyle(BoardPalette.green)}
                }
            }
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
        .onChange(of:item){_,new in into=deck.trip(id)?.items.first(where:{$0.id==new})?.bagID;applied=false}
        .onChange(of:into){_,_ in applied=false}
    }
}
#if DEBUG
#Preview("Bags"){TripPreview{BagsScreen(id:$0)}}
#Preview("Bag editor"){TripPreview{BagEditor(tripID:$0,original:nil)}}
#Preview("Move planner"){TripPreview{MovePlanner(id:$0)}}
#endif

