import Foundation

protocol LifeExperienceRepositoryProtocol {
    func load() throws -> [LifeExperienceRecord]
    func save(_ records: [LifeExperienceRecord]) throws
    func copyMedia(data: Data, fileExtension: String) throws -> String
    func removeMedia(relativePath: String) throws
    func mediaURL(relativePath: String) -> URL
}

struct LifeExperienceRepository: LifeExperienceRepositoryProtocol {
    private let fileManager: FileManager
    private let rootURL: URL
    private var recordsURL: URL { rootURL.appendingPathComponent("records.json") }
    private var mediaDirectoryURL: URL { rootURL.appendingPathComponent("media", isDirectory: true) }

    init(rootURL: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        // Closed Beta local-first storage under Application Support.
        let applicationSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        self.rootURL = rootURL ?? applicationSupport.appendingPathComponent("life-experiences", isDirectory: true)
    }

    func load() throws -> [LifeExperienceRecord] {
        try prepareDirectories()
        guard fileManager.fileExists(atPath: recordsURL.path) else {
            try save(LifeExperienceRecord.seeds)
            return LifeExperienceRecord.seeds
        }
        let data = try Data(contentsOf: recordsURL)
        let rawObjects = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]]
        let needsYearStoryMigration = rawObjects?.contains {
                $0["age"] == nil || $0["season"] == nil || $0["yearTagline"] == nil ||
                $0["yearNarrative"] == nil || $0["importantMoments"] == nil || $0["keywords"] == nil ||
                $0["retrospective"] == nil || $0["retrospectiveDate"] == nil ||
                $0["lifeStage"] == nil || $0["importantStories"] == nil || $0["experiences"] == nil
        } == true
        var records = try JSONDecoder().decode([LifeExperienceRecord].self, from: data)
        var needsSave = needsYearStoryMigration
        if let index = records.firstIndex(where: { $0.id == "2001" }),
           let currentSeed = LifeExperienceRecord.seeds.first(where: { $0.id == "2001" }) {
            if records[index].heroAssetName == "6eb" {
                records[index].heroAssetName = currentSeed.heroAssetName
                needsSave = true
            }
            if records[index].quote == "那一天，我来到这个世界，被家人温柔地接住。" {
                records[index].quote = currentSeed.quote
                needsSave = true
            }
            if records[index].thoughts == "虽然那时还没有清晰的记忆，但家人的讲述和旧照片，让我知道自己从爱与烟火气中出发。" {
                records[index].thoughts = currentSeed.thoughts
                needsSave = true
            }
            if records[index].story == "这一年，你来到江西的一座小城。故乡、家人和最初的生活气息，成为后来每一次回望时的坐标。" {
                records[index].story = currentSeed.story
                needsSave = true
            }
            if records[index].importantMoments == ["第一次睁开眼睛", "第一次被家人抱在怀里", "第一次回到温暖的家"] {
                records[index].importantMoments = currentSeed.importantMoments
                needsSave = true
            }
            if records[index].keywords == ["新生", "家人", "温暖", "故乡", "开始"] {
                records[index].keywords = currentSeed.keywords
                needsSave = true
            }
        }
        if needsSave { try save(records) }
        return records
    }

    func save(_ records: [LifeExperienceRecord]) throws {
        try prepareDirectories()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(records).write(to: recordsURL, options: .atomic)
    }

    func copyMedia(data: Data, fileExtension: String) throws -> String {
        try prepareDirectories()
        let cleanedExtension = fileExtension.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        let filename = UUID().uuidString + "." + (cleanedExtension.isEmpty ? "jpg" : cleanedExtension.lowercased())
        let relativePath = "media/\(filename)"
        try data.write(to: mediaURL(relativePath: relativePath), options: .atomic)
        return relativePath
    }

    func removeMedia(relativePath: String) throws {
        let url = mediaURL(relativePath: relativePath)
        guard fileManager.fileExists(atPath: url.path) else { return }
        try fileManager.removeItem(at: url)
    }

    func mediaURL(relativePath: String) -> URL {
        rootURL.appendingPathComponent(relativePath)
    }

    private func prepareDirectories() throws {
        try fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: mediaDirectoryURL, withIntermediateDirectories: true)
    }
}
