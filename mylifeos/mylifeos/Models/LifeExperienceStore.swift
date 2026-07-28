import Combine
import Foundation

@MainActor
final class LifeExperienceStore: ObservableObject {
    @Published private(set) var records: [LifeExperienceRecord]
    @Published var errorMessage: String?

    private let repository: LifeExperienceRepositoryProtocol

    init(repository: LifeExperienceRepositoryProtocol = LifeExperienceRepository()) {
        self.repository = repository
        do {
            records = try repository.load()
        } catch {
            records = LifeExperienceRecord.seeds
            errorMessage = "经历数据读取失败：\(error.localizedDescription)"
        }
    }

    func record(id: String) -> LifeExperienceRecord? {
        records.first { $0.id == id }
    }

    @discardableResult
    func update(_ record: LifeExperienceRecord) -> Bool {
        guard let index = records.firstIndex(where: { $0.id == record.id }) else { return false }
        var normalized = record
        normalized.prepareForPersistence()
        var candidate = records
        candidate[index] = normalized
        return persist(candidate, failurePrefix: "经历保存失败")
    }

    @discardableResult
    func toggleFavorite(id: String) -> Bool {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return false }
        var candidate = records
        candidate[index].isFavorite.toggle()
        return persist(candidate, failurePrefix: "收藏状态保存失败")
    }

    @discardableResult
    func addSupplement(
        id: String,
        text: String,
        imageData: Data?,
        fileExtension: String = "jpg"
    ) -> Bool {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return false }
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty || imageData != nil else { return false }

        var candidate = records
        if !trimmedText.isEmpty {
            candidate[index].supplements.append(trimmedText)
        }

        var copiedPath: String?
        do {
            if let imageData {
                let path = try repository.copyMedia(data: imageData, fileExtension: fileExtension)
                copiedPath = path
                candidate[index].attachments.append(
                    LifeExperienceAttachment(id: UUID().uuidString, source: .localFile, value: path)
                )
            }
            try repository.save(candidate)
            records = candidate
            errorMessage = nil
            return true
        } catch {
            if let copiedPath {
                try? repository.removeMedia(relativePath: copiedPath)
            }
            errorMessage = "补充经历保存失败：\(error.localizedDescription)"
            return false
        }
    }

    @discardableResult
    func removeAttachment(recordID: String, attachmentID: String) -> Bool {
        guard let recordIndex = records.firstIndex(where: { $0.id == recordID }),
              let attachment = records[recordIndex].attachments.first(where: { $0.id == attachmentID }) else {
            return false
        }

        var candidate = records
        candidate[recordIndex].attachments.removeAll { $0.id == attachmentID }
        guard persist(candidate, failurePrefix: "照片移除失败") else { return false }

        if attachment.source == .localFile {
            do {
                try repository.removeMedia(relativePath: attachment.value)
            } catch {
                errorMessage = "照片已移除，但本地文件清理失败：\(error.localizedDescription)"
            }
        }
        return true
    }

    @discardableResult
    func delete(id: String) -> Bool {
        guard let record = record(id: id) else { return false }
        let localPaths = record.attachments.compactMap { attachment in
            attachment.source == .localFile ? attachment.value : nil
        }
        let candidate = records
            .filter { $0.id != id }
            .map { current -> LifeExperienceRecord in
                var updated = current
                updated.relatedExperienceIDs.removeAll { $0 == id }
                return updated
            }

        guard persist(candidate, failurePrefix: "经历删除失败") else { return false }
        do {
            for path in localPaths {
                try repository.removeMedia(relativePath: path)
            }
        } catch {
            errorMessage = "经历已删除，但本地附件清理失败：\(error.localizedDescription)"
        }
        return true
    }

    func mediaURL(relativePath: String) -> URL {
        repository.mediaURL(relativePath: relativePath)
    }

    func clearError() {
        errorMessage = nil
    }

    private func persist(_ candidate: [LifeExperienceRecord], failurePrefix: String) -> Bool {
        do {
            try repository.save(candidate)
            records = candidate
            errorMessage = nil
            return true
        } catch {
            errorMessage = "\(failurePrefix)：\(error.localizedDescription)"
            return false
        }
    }
}
