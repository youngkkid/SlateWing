import SwiftUI
enum PackFilter:String,CaseIterable,Identifiable{case all="All",remaining="Unpacked",essential="Essentials",unassigned="No bag";var id:String{rawValue}}
struct Checklist:View{
    let id:UUID
    @EnvironmentObject private var deck:FlightDeck
    @AppStorage("massUnit") private var unit:MassUnit = .kg
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var editor:ItemEdit?
    @State private var deleting:UUID?
    @State private var filter:PackFilter = .all
    var body:some View{
        FlightScreen{
            BoardTitle(code:"PACK / CHECK",title:"Checklist",detail:"Tick whole item rows when packed. Enter a per-unit weight or leave it unknown.")
            ActionButton(title:"Add item"){editor=ItemEdit(value:nil)}.accessibilityIdentifier("addItem")
            Picker("Filter",selection:$filter){ForEach(PackFilter.allCases){Text($0.rawValue).tag($0)}}.pickerStyle(.menu).accessibilityIdentifier("itemFilter")
            if let t=deck.trip(id){
                let items=t.items.filter{i in switch filter{case .all:true;case .remaining:!i.packed;case .essential:i.essential;case .unassigned:i.bagID==nil}}
                Text("\(t.packedCount) of \(t.items.count) packed").font(.headline.monospaced()).accessibilityIdentifier("packedCount")
                if items.isEmpty{Ticket{Text("Nothing in this view").font(.headline);Text("Add an item or change the filter.").foregroundStyle(BoardPalette.secondary)}}
                ForEach(items){i in
                    Ticket{
                        HStack(alignment:.top,spacing:12){
                            Button{if reduced{_ = deck.toggle(id,i.id)}else{withAnimation(.easeInOut(duration:0.15)){_ = deck.toggle(id,i.id)}}}label:{Image(systemName:i.packed ? "checkmark.square.fill":"square").font(.system(size:26)).foregroundStyle(BoardPalette.green).frame(minWidth:44,minHeight:44)}.buttonStyle(.plain).accessibilityLabel(i.packed ? "Unpack \(i.name)":"Pack \(i.name)").accessibilityIdentifier("pack-\(i.name)")
                            VStack(alignment:.leading,spacing:4){
                                Text(i.name).font(.headline)
                                Label(i.category.rawValue,systemImage:i.category.icon).font(.caption).foregroundStyle(BoardPalette.secondary)
                                Text("\(i.quantity) × "+(i.mass.map{unit.display($0)} ?? "unknown weight")).font(.caption.monospaced())
                                Text(t.bags.first(where:{$0.id==i.bagID})?.name ?? "Unassigned").font(.caption).foregroundStyle(i.bagID==nil ? BoardPalette.warning:BoardPalette.secondary)
                                if i.essential{Text("ESSENTIAL").font(.caption2.weight(.black)).foregroundStyle(BoardPalette.green)}
                                if !i.notes.isEmpty{Text(i.notes).font(.caption).foregroundStyle(BoardPalette.secondary)}
                            };Spacer(minLength:0)
                        }
                        HStack{Button("Edit"){editor=ItemEdit(value:i)}.accessibilityIdentifier("edit-\(i.name)");Spacer();Menu("Actions"){Button("Save as reusable item"){_ = deck.saveTemplate(i)};Button("Delete item",role:.destructive){deleting=i.id}}}.font(.subheadline)
                    }
                }
            }
        }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .sheet(item:$editor){ItemEditor(tripID:id,original:$0.value)}
            .confirmationDialog("Delete this item?",isPresented:Binding(get:{deleting != nil},set:{if !$0{deleting=nil}}),titleVisibility:.visible){Button("Delete item",role:.destructive){if let i=deleting{_ = deck.deleteItem(id,i)};deleting=nil};Button("Cancel",role:.cancel){deleting=nil}}
    }
}
struct ItemEdit:Identifiable{let id=UUID();let value:PackItem?}
struct ItemEditor:View{
    let tripID:UUID;let original:PackItem?
    @EnvironmentObject private var deck:FlightDeck
    @Environment(\.dismiss) private var dismiss
    @AppStorage("massUnit") private var unit:MassUnit = .kg
    @FocusState private var focus:Bool
    @State private var name=""
    @State private var category:PackCategory = .clothes
    @State private var qty=1
    @State private var mass=""
    @State private var essential=true
    @State private var bagID:UUID?
    @State private var notes=""
    @State private var packed=false
    @State private var error:String?
    @State private var discard=false
    var body:some View{
        NavigationStack{
            FlightScreen{
                BoardTitle(code:"ITEM / MANIFEST",title:original == nil ? "Add item":"Edit item",detail:"Weight is per unit. Leave it blank if you have not weighed the item.")
                Ticket{Text("Item name").font(.headline);TextField("Item name",text:$name).focused($focus).textFieldStyle(.roundedBorder).accessibilityIdentifier("itemName");Picker("Category",selection:$category){ForEach(PackCategory.allCases){Text($0.rawValue).tag($0)}};Stepper("Quantity: \(qty)",value:$qty,in:1...99)}
                Ticket{Text("Weight per unit (\(unit.rawValue))").font(.headline);TextField("Unknown if blank",text:$mass).keyboardType(.decimalPad).focused($focus).textFieldStyle(.roundedBorder).accessibilityIdentifier("itemMass");if focus{Button("Done typing"){focus=false}}}
                Ticket{
                    Picker("Bag",selection:$bagID){Text("Unassigned").tag(UUID?.none);ForEach(deck.trip(tripID)?.bags ?? []){Text($0.name).tag(Optional($0.id))}}.accessibilityIdentifier("itemBag")
                    Toggle("Essential",isOn:$essential);Toggle("Packed",isOn:$packed)
                }
                Ticket{Text("Notes").font(.headline);TextField("Optional notes",text:$notes,axis:.vertical).lineLimit(2...5).focused($focus).textFieldStyle(.roundedBorder)}
                ActionButton(title:"Save item"){save()}
            }.navigationTitle("").navigationBarTitleDisplayMode(.inline)
                .toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){discard=true}};ToolbarItem(placement:.confirmationAction){Button("Save"){save()}.accessibilityIdentifier("itemSave")}}
                .interactiveDismissDisabled()
                .confirmationDialog("Discard unsaved changes?",isPresented:$discard,titleVisibility:.visible){Button("Discard",role:.destructive){dismiss()};Button("Keep editing",role:.cancel){}}
                .alert("Check item",isPresented:Binding(get:{error != nil},set:{if !$0{error=nil}})){Button("OK",role:.cancel){}}message:{Text(error ?? "")}
                .onAppear{if let i=original{name=i.name;category=i.category;qty=i.quantity;mass=i.mass.map{unit.input($0)} ?? "";essential=i.essential;bagID=i.bagID;notes=i.notes;packed=i.packed}}
        }
    }
    func save(){
        guard let n=Check.name(name)else{error="Enter an item name from 1 to 72 characters.";return}
        let blank=mass.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty
        let g=blank ? nil:unit.edited(mass,original:original?.mass)
        guard blank || g != nil else{error="Weight must be nonnegative and at most "+unit.display(100000)+", or blank if unknown.";return}
        guard notes.count<=1000 else{error="Notes must be 1000 characters or fewer.";return}
        var item=original ?? PackItem(name:n,category:category,quantity:qty,mass:g,essential:essential,packed:packed,bagID:bagID,notes:notes)
        item.name=n;item.category=category;item.quantity=qty;item.mass=g;item.essential=essential;item.packed=packed;item.bagID=bagID;item.notes=notes
        if deck.saveItem(tripID,item){dismiss()}
    }
}
#if DEBUG
#Preview("Checklist"){TripPreview{Checklist(id:$0)}}
#Preview("Item editor"){TripPreview{ItemEditor(tripID:$0,original:nil)}}
#endif

