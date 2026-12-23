import SwiftUI
@MainActor final class FlightDeck:ObservableObject{
    @Published private(set) var archive=TravelArchive()
    @Published private(set) var available=true
    @Published var error:String?
    private let storage:TripStorage
    init(storage:TripStorage = .standard){self.storage=storage;do{archive=try storage.load()}catch{available=false;self.error="Your saved trips could not be opened. The existing archive has not been changed."}}
    func trip(_ id:UUID)->TravelTrip?{archive.trips.first{$0.id==id}}
    @discardableResult private func commit(_ edit:(inout TravelArchive)->Void)->Bool{
        guard available else{error="Your archive is unavailable. Reopen Slate Wing to try again.";return false}
        var copy=archive;edit(&copy);copy.award()
        guard copy.valid else{error="That change is invalid. No data was changed.";return false}
        do{try storage.save(copy);archive=copy;return true}catch{self.error="Couldn't save. Your previous data is safe. Try again.";return false}
    }
    @discardableResult func saveTrip(_ trip:TravelTrip)->Bool{
        commit{if let i=$0.trips.firstIndex(where:{$0.id==trip.id}){$0.trips[i]=trip}else{$0.trips.append(trip)}}
    }
    @discardableResult private func editTrip(_ id:UUID,_ edit:(inout TravelTrip)->Void)->Bool{
        guard let i=archive.trips.firstIndex(where:{$0.id==id})else{return false};return commit{edit(&$0.trips[i])}
    }
    @discardableResult func deleteTrip(_ id:UUID)->Bool{commit{$0.trips.removeAll{$0.id==id}}}
    @discardableResult func saveBag(_ tripID:UUID,_ bag:Bag)->Bool{editTrip(tripID){t in if let i=t.bags.firstIndex(where:{$0.id==bag.id}){t.bags[i]=bag}else{t.bags.append(bag)}}}
    @discardableResult func deleteBag(_ tripID:UUID,_ id:UUID)->Bool{editTrip(tripID){t in t.bags.removeAll{$0.id==id};for i in t.items.indices where t.items[i].bagID==id{t.items[i].bagID=nil}}}
    @discardableResult func saveItem(_ tripID:UUID,_ item:PackItem)->Bool{
        guard let t=trip(tripID) else{return false}
        let changed=t.items.first(where:{$0.id==item.id}).map{$0.bagID != item.bagID} ?? false
        guard let idx=archive.trips.firstIndex(where:{$0.id==tripID})else{return false}
        return commit{a in if let i=a.trips[idx].items.firstIndex(where:{$0.id==item.id}){a.trips[idx].items[i]=item}else{a.trips[idx].items.append(item)};if changed{a.moves+=1}}
    }
    @discardableResult func toggle(_ tripID:UUID,_ id:UUID)->Bool{editTrip(tripID){t in if let i=t.items.firstIndex(where:{$0.id==id}){t.items[i].packed.toggle()}}}
    @discardableResult func deleteItem(_ tripID:UUID,_ id:UUID)->Bool{editTrip(tripID){$0.items.removeAll{$0.id==id}}}
    @discardableResult func move(_ tripID:UUID,_ id:UUID,to:UUID?)->Bool{
        guard let idx=archive.trips.firstIndex(where:{$0.id==tripID}),let old=archive.trips[idx].items.first(where:{$0.id==id}),old.bagID != to,let project=archive.trips[idx].projected(itemID:id,to:to) else{return false}
        return commit{$0.trips[idx]=project;$0.moves+=1}
    }
    @discardableResult func saveTemplate(_ item:PackItem)->Bool{commit{$0.templates.append(Template(item:item))}}
    @discardableResult func deleteTemplate(_ id:UUID)->Bool{commit{$0.templates.removeAll{$0.id==id}}}
    #if DEBUG
    @discardableResult func sample()->Bool{
        if !archive.trips.isEmpty{return true}
        let start=Calendar.current.startOfDay(for:Date());var t=TravelTrip(name:"Weekend in Porto",start:start,end:Calendar.current.date(byAdding:.day,value:3,to:start)!)
        let bag=Bag(name:"Carry-on",limit:8000,tare:2200);t.bags=[bag,Bag(name:"Personal bag",limit:3000,tare:500)]
        t.items=[PackItem(name:"Sweater",category:.clothes,quantity:1,mass:450,essential:true,packed:true,bagID:bag.id,notes:""),PackItem(name:"Camera",category:.electronics,quantity:1,mass:nil,essential:false,packed:false,bagID:nil,notes:"Weigh before leaving")]
        return saveTrip(t)
    }
    #endif
}

