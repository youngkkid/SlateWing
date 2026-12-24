import Foundation
struct TripStorage {
    let url:URL
    static let standard=TripStorage(url:URL.applicationSupportDirectory.appending(path:"SlateWing",directoryHint:.isDirectory).appending(path:"travel.json"))
    func load() throws -> TravelArchive {
        let data:Data
        do { data=try Data(contentsOf:url) }
        catch let e as CocoaError where e.code == .fileReadNoSuchFile { return TravelArchive() }
        let v=try JSONDecoder().decode(TravelArchive.self,from:data)
        guard v.valid else{throw CocoaError(.fileReadCorruptFile)}
        return v
    }
    func save(_ value:TravelArchive)throws{
        try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true)
        try JSONEncoder().encode(value).write(to:url,options:.atomic)
    }
}

