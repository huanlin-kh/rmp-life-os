import Foundation
actor PlanningFileRepository: PlanningAggregateRepository {
    typealias FailureHook = @Sendable (PlanningPersistenceFailurePoint) throws -> Void
    typealias ProtectionHook = @Sendable (URL) throws -> Void
    typealias TransactionIDProvider = @Sendable () -> String
    typealias ISOTimeProvider = @Sendable () -> String
    private let rootURL: URL
    private let failureHook: FailureHook
    private let protectionHook: ProtectionHook
    private let transactionIDProvider: TransactionIDProvider
    private let isoTimeProvider: ISOTimeProvider
    private let fileManager = FileManager.default
    init(rootURL: URL? = nil,
         failureHook: @escaping FailureHook = { _ in }, protectionHook: ProtectionHook? = nil,
         transactionIDProvider: @escaping TransactionIDProvider = { UUID().uuidString }, isoTimeProvider: @escaping ISOTimeProvider = { PlanningFileRepository.currentISOTime() }
    ) {
        self.rootURL = rootURL ?? PlanningFileRepository.productionRootURL()
        self.failureHook = failureHook
        self.protectionHook = protectionHook ?? { url in
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.complete],
                ofItemAtPath: url.path
            )
        }
        self.transactionIDProvider = transactionIDProvider
        self.isoTimeProvider = isoTimeProvider
    }
    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
        do {
            let goal = try goalLocation(request.aggregate.id)
            let aggregateBytes = try PlanningPersistenceEncoding.encodeAggregate(request.aggregate)
            let transaction = try safeTransactionID(transactionIDProvider())
            let stored = try resolveForSave(goalId: request.aggregate.id, goal: goal)
            var retainedWarnings: [PlanningPersistenceWarning] = []
            let storedVersion = try preflightVersions(request, storedHead: stored?.head)
            let delta = try extractEventDelta(request.aggregate.events, after: storedVersion,
                                              through: request.aggregate.aggregateVersion)
            let eventBytes = try PlanningPersistenceEncoding.encodeEventDelta(delta)
            let plan = try PlanningPersistenceEngine.makeCommitPlan(request: request, storedHead: stored?.head,
                                                                    encodedAggregate: aggregateBytes,
                                                                    encodedEventDelta: eventBytes)
            let metadataBytes = try PlanningPersistenceEncoding.encodeJSON(plan.metadata)
            let headBytes = try PlanningPersistenceEncoding.encodeJSON(plan.head)
            let target = goal.commits.appendingPathComponent(plan.head.commitDirectory, isDirectory: true)
            try prepareRoot()
            try updateGoalMarker(goal, committed: false)
            try prepareGoalDirectories(goal)
            if let stored {
                let repaired = try resolve(goalId: request.aggregate.id, goal: goal, repair: true)
                guard repaired.commit.head == stored.head else {
                    throw persistenceError(.versionConflict, goalId: request.aggregate.id)
                }
                retainedWarnings = repaired.warnings
            } else {
                _ = try quarantineOrphanStaging(goal)
                _ = try quarantineGoalPointerTemporaries(goal)
            }
            try quarantineRootPointerTemporaries()
            if fileManager.fileExists(atPath: target.path) {
                _ = try quarantine(goal: goal, source: target, label: "orphan-\(plan.head.commitDirectory)")
            }
            let staged = goal.staging.appendingPathComponent(transaction, isDirectory: true)
            try createProtectedDirectory(staged)
            try failureHook(.afterStagingDirectory)
            try writeProtected(aggregateBytes, to: staged.appendingPathComponent("aggregate.json"))
            try failureHook(.afterAggregateWrite)
            try writeProtected(eventBytes, to: staged.appendingPathComponent("events.jsonl"))
            try failureHook(.afterEventWrite)
            try writeProtected(metadataBytes, to: staged.appendingPathComponent("metadata.json"))
            try failureHook(.afterMetadataWrite)
            _ = try validateCommitDirectory(staged, expectedHead: plan.head, goalId: plan.goalId,
                                            validateParentsIn: goal,
                                            requiresCanonicalDirectoryName: false)
            try failureHook(.afterStagedValidation)
            try fileManager.moveItem(at: staged, to: target)
            try protectTree(target)
            try failureHook(.afterCommitMove)
            if let previous = stored?.head {
                try replaceProtected(try PlanningPersistenceEncoding.encodeJSON(previous),
                                     at: goal.backupHead,
                                     temporaryName: ".HEAD.backup.tmp-\(transaction)")
            }
            try failureHook(.afterBackupHeadReplace)
            try updateGoalMarker(goal, committed: true)
            try replaceProtected(headBytes, at: goal.primaryHead, temporaryName: ".HEAD.tmp-\(transaction)")
            try failureHook(.afterPrimaryHeadReplace)
            var warnings = retainedWarnings
            do {
                try updateIndex(with: plan.indexEntry, transaction: transaction)
            } catch {
                warnings.append(warning(.indexUpdateDeferred, goalId: plan.goalId))
            }
            return PlanningCommitReceipt(goalId: plan.goalId, storedVersion: plan.targetAggregateVersion,
                                         commitHash: plan.head.commitHash,
                                         committedAt: plan.metadata.committedAt,
                                         warnings: deduplicated(warnings))
        } catch let error as PlanningPersistenceError {
            throw error
        } catch {
            throw persistenceError(.ioOperationFailed)
        }
    }
    func load(goalId: String) async throws -> PlanningLoadResult {
        do {
            try prepareRoot()
            let goal = try goalLocation(goalId)
            if try hasGoalMarker("unrecoverable", goal: goal) { throw persistenceError(.storeCorrupted, goalId: goalId) }
            guard fileManager.fileExists(atPath: goal.root.path) else {
                if try hasGoalMarker("committed", goal: goal) { throw persistenceError(.storeCorrupted, goalId: goalId) }
                throw persistenceError(.goalNotFound, goalId: goalId)
            }
            let outcome = try resolve(goalId: goalId, goal: goal, repair: true)
            return PlanningLoadResult(
                aggregate: outcome.commit.aggregate,
                source: outcome.source == .primary ? .primary : .recovered,
                recoveredFromVersion: outcome.source == .primary ? nil : outcome.commit.head.aggregateVersion,
                warnings: outcome.warnings
            )
        } catch let error as PlanningPersistenceError {
            throw error
        } catch {
            throw persistenceError(.ioOperationFailed, goalId: goalId)
        }
    }
    func list() async throws -> [PlanningStoredGoalSummary] {
        do {
            try prepareRoot()
            let goalsURL = rootURL.appendingPathComponent("goals", isDirectory: true)
            let components = try directoryURLs(goalsURL, keys: [.isDirectoryKey])
            try validateRootGoalMarkers(components)
            var entries: [PlanningPersistenceIndexEntry] = []
            for directory in components {
                guard try isDirectory(directory),
                      let goalId = try? PlanningPersistenceEncoding.decodeGoalPathComponent(directory.lastPathComponent) else {
                    try quarantineRootArtifact(directory, label: "goal-directory")
                    throw persistenceError(.storeCorrupted)
                }
                let goal = try goalLocation(goalId)
                let outcome: Resolution
                do {
                    if try cleanRetryableGoal(goalId: goalId, goal: goal) { continue }
                    outcome = try resolve(goalId: goalId, goal: goal, repair: true)
                }
                catch { try handleGoalResolutionFailure(error, directory: directory) }
                entries.append(indexEntry(from: outcome.commit.metadata))
            }
            entries = try PlanningPersistenceIndexCodec.sortedEntries(entries)
            let rebuilt = PlanningPersistenceIndex(
                storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion,
                entries: entries
            )
            try quarantineCorruptIndexArtifacts()
            let existing = fileManager.fileExists(atPath: indexURL.path)
                ? try PlanningPersistenceIndexCodec.decode(readData(indexURL, maxBytes: Self.descriptorMaxBytes))
                : nil
            if existing != rebuilt {
                try writeIndex(rebuilt, transaction: try safeTransactionID(transactionIDProvider()))
            }
            return entries.map {
                PlanningStoredGoalSummary(
                    goalId: $0.goalId,
                    aggregateVersion: $0.aggregateVersion,
                    normalizedText: $0.normalizedText,
                    goalStatus: $0.goalStatus,
                    updatedAt: $0.updatedAt
                )
            }
        } catch let error as PlanningPersistenceError {
            if error.code == .goalNotFound { throw persistenceError(.storeCorrupted) }
            throw error
        } catch {
            throw persistenceError(.storeCorrupted)
        }
    }
    func recover(goalId: String) async throws -> PlanningRecoveryResult {
        do {
            try prepareRoot()
            let goal = try goalLocation(goalId)
            if try hasGoalMarker("unrecoverable", goal: goal) { throw persistenceError(.storeCorrupted, goalId: goalId) }
            guard fileManager.fileExists(atPath: goal.root.path) else {
                if try hasGoalMarker("committed", goal: goal) { throw persistenceError(.storeCorrupted, goalId: goalId) }
                throw persistenceError(.goalNotFound, goalId: goalId)
            }
            let outcome = try resolve(goalId: goalId, goal: goal, repair: true, forceRecoveryReport: true)
            return PlanningRecoveryResult(
                goalId: goalId,
                restoredVersion: outcome.commit.head.aggregateVersion,
                quarantinedArtifactIds: outcome.quarantined,
                indexRebuilt: outcome.indexRebuilt,
                warnings: outcome.warnings
            )
        } catch let error as PlanningPersistenceError {
            throw error
        } catch {
            throw persistenceError(.ioOperationFailed, goalId: goalId)
        }
    }
    private enum CandidateSource { case primary, backup, historical }
    private struct GoalLocation {
        let root: URL
        let commits: URL
        let staging: URL
        let quarantine: URL
        let primaryHead: URL
        let backupHead: URL
    }
    private struct ValidatedCommit {
        let head: PlanningPersistenceHead
        let metadata: PlanningPersistenceMetadata
        let aggregate: PlanningContractAggregate
    }
    private struct Resolution {
        let commit: ValidatedCommit
        let source: CandidateSource
        let quarantined: [String]
        let indexRebuilt: Bool
        let warnings: [PlanningPersistenceWarning]
    }
    private var indexURL: URL { rootURL.appendingPathComponent("index.json") }
    private var backupIndexURL: URL { rootURL.appendingPathComponent("index.backup.json") }
    private func goalLocation(_ goalId: String) throws -> GoalLocation {
        let component = try PlanningPersistenceEncoding.encodeGoalPathComponent(goalId)
        let root = rootURL.appendingPathComponent("goals", isDirectory: true)
            .appendingPathComponent(component, isDirectory: true)
        return GoalLocation(
            root: root,
            commits: root.appendingPathComponent("commits", isDirectory: true),
            staging: root.appendingPathComponent("staging", isDirectory: true),
            quarantine: root.appendingPathComponent("quarantine", isDirectory: true),
            primaryHead: root.appendingPathComponent("HEAD.json"),
            backupHead: root.appendingPathComponent("HEAD.backup.json")
        )
    }
    private func prepareRoot() throws {
        try createProtectedDirectory(rootURL)
        try createProtectedDirectory(rootURL.appendingPathComponent("goals", isDirectory: true))
        try createProtectedDirectory(rootURL.appendingPathComponent("quarantine", isDirectory: true))
    }
    private func prepareGoalDirectories(_ goal: GoalLocation) throws {
        try createProtectedDirectory(goal.root)
        try createProtectedDirectory(goal.commits)
        try createProtectedDirectory(goal.staging)
        try createProtectedDirectory(goal.quarantine)
    }
    private func resolveForSave(goalId: String, goal: GoalLocation) throws -> ValidatedCommit? {
        if try hasGoalMarker("unrecoverable", goal: goal) { throw persistenceError(.storeCorrupted, goalId: goalId) }
        guard fileManager.fileExists(atPath: goal.root.path) else {
            if try hasGoalMarker("committed", goal: goal) { throw persistenceError(.storeCorrupted, goalId: goalId) }
            return nil
        }
        let hasDurableArtifact = try (hasGoalMarker("committed", goal: goal)
            || fileManager.fileExists(atPath: goal.primaryHead.path)
            || fileManager.fileExists(atPath: goal.backupHead.path)
            || !directoryNames(goal.commits).isEmpty
            || directoryNames(goal.quarantine).contains { !$0.hasPrefix("retryable-") })
        if hasDurableArtifact {
            return try resolve(goalId: goalId, goal: goal, repair: false).commit
        }
        let hasRetryableOrphan = try (!directoryNames(goal.staging).isEmpty
            || directoryNames(goal.root).contains { $0.hasPrefix(".HEAD") && $0.contains(".tmp-") }
            || hasGoalMarker("retryable", goal: goal)
            || directoryNames(goal.quarantine).contains { $0.hasPrefix("retryable-") })
        guard hasRetryableOrphan else { throw persistenceError(.storeCorrupted, goalId: goalId) }
        return nil
    }
    private func resolve(goalId: String, goal: GoalLocation, repair: Bool, forceRecoveryReport: Bool = false) throws -> Resolution {
        var corrupt: [(URL, String)] = []
        var selected: (ValidatedCommit, CandidateSource)?
        var quarantined = repair ? try quarantineOrphanStaging(goal) + quarantineGoalPointerTemporaries(goal) : []
        if repair { try quarantineRootPointerTemporaries() }
        let inventory = try commitInventory(goal.commits)
        corrupt.append(contentsOf: inventory.corrupt.map { ($0, "commits/\($0.lastPathComponent)") })
        if fileManager.fileExists(atPath: goal.primaryHead.path) {
            do {
                selected = (try validateHeadCandidate(goal.primaryHead, goalId: goalId, goal: goal), .primary)
            } catch {
                try rethrowTransient(error)
                corrupt.append((goal.primaryHead, "HEAD.json"))
                if let commit = try independentlyCorruptCommitReferenced(by: goal.primaryHead, goalId: goalId, goal: goal) {
                    corrupt.append((commit, "commits/\(commit.lastPathComponent)"))
                }
            }
        }
        if selected == nil, fileManager.fileExists(atPath: goal.backupHead.path) {
            do {
                selected = (try validateHeadCandidate(goal.backupHead, goalId: goalId, goal: goal), .backup)
            } catch {
                try rethrowTransient(error)
                corrupt.append((goal.backupHead, "HEAD.backup.json"))
                if let commit = try independentlyCorruptCommitReferenced(by: goal.backupHead, goalId: goalId, goal: goal) {
                    corrupt.append((commit, "commits/\(commit.lastPathComponent)"))
                }
            }
        }
        if selected == nil {
            for directory in inventory.valid {
                do {
                    let version = try commitVersion(directory.lastPathComponent)
                    let provisional = PlanningPersistenceHead(
                        storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion,
                        goalId: goalId,
                        aggregateVersion: version,
                        commitDirectory: directory.lastPathComponent,
                        commitHash: try metadataCommitHash(directory)
                    )
                    selected = (try validateCommitDirectory(directory, expectedHead: provisional, goalId: goalId, validateParentsIn: goal), .historical)
                    break
                } catch {
                    try rethrowTransient(error)
                    corrupt.append((directory, "commits/\(directory.lastPathComponent)"))
                }
            }
        }
        guard let (commit, source) = selected else {
            if repair {
                for (url, label) in corrupt where fileManager.fileExists(atPath: url.path) {
                    _ = try quarantine(
                        goal: goal,
                        source: url,
                        label: label.replacingOccurrences(of: "/", with: "-")
                    )
                }
            }
            throw persistenceError(.storeCorrupted, goalId: goalId)
        }
        var warnings: [PlanningPersistenceWarning] = []
        if repair {
            try updateGoalMarker(goal, committed: true)
        }
        var indexRebuilt = false
        let needsRepair = source != .primary || forceRecoveryReport
        if repair {
            let selectedURL = goal.commits.appendingPathComponent(commit.head.commitDirectory, isDirectory: true).standardizedFileURL
            for (url, label) in corrupt where fileManager.fileExists(atPath: url.path) {
                guard url.standardizedFileURL != selectedURL else { continue }
                quarantined.append(
                    try quarantine(
                        goal: goal,
                        source: url,
                        label: label.replacingOccurrences(of: "/", with: "-")
                    )
                )
            }
        }
        if repair && needsRepair {
            let transaction = try safeTransactionID(transactionIDProvider())
            try replaceProtected(
                try PlanningPersistenceEncoding.encodeJSON(commit.head),
                at: goal.primaryHead,
                temporaryName: ".HEAD.recovery.tmp-\(transaction)"
            )
            do {
                try rebuildIndex(transaction: transaction)
                indexRebuilt = true
            } catch {
                warnings.append(warning(.indexUpdateDeferred, goalId: goalId))
            }
        }
        if source == .backup {
            warnings.append(warning(.recoveredFromBackupHead, goalId: goalId, recoveredVersion: commit.head.aggregateVersion))
        } else if source == .historical {
            warnings.append(warning(.recoveredFromHistoricalCommit, goalId: goalId, recoveredVersion: commit.head.aggregateVersion))
        }
        if !quarantined.isEmpty {
            warnings.append(warning(.corruptArtifactQuarantined, goalId: goalId))
        }
        if indexRebuilt {
            warnings.append(warning(.indexRebuilt, goalId: goalId))
        }
        return Resolution(
            commit: commit,
            source: source,
            quarantined: quarantined,
            indexRebuilt: indexRebuilt,
            warnings: warnings
        )
    }
    private func validateHeadCandidate(_ url: URL, goalId: String, goal: GoalLocation) throws -> ValidatedCommit {
        let bytes = try readData(url, maxBytes: Self.descriptorMaxBytes)
        let head = try JSONDecoder().decode(PlanningPersistenceHead.self, from: bytes)
        guard try PlanningPersistenceEncoding.encodeJSON(head) == bytes else {
            throw persistenceError(.integrityMismatch, goalId: goalId)
        }
        try PlanningPersistenceValidator.validateHead(head, goalId: goalId)
        let directory = goal.commits.appendingPathComponent(head.commitDirectory, isDirectory: true)
        return try validateCommitDirectory(directory, expectedHead: head, goalId: goalId, validateParentsIn: goal)
    }
    private func independentlyCorruptCommitReferenced(by headURL: URL, goalId: String, goal: GoalLocation) throws -> URL? {
        let bytes: Data
        do { bytes = try readData(headURL, maxBytes: Self.descriptorMaxBytes) }
        catch { try rethrowTransient(error); return nil }
        guard let rawHead = try? JSONDecoder().decode(PlanningPersistenceHead.self, from: bytes),
              let version = try? commitVersion(rawHead.commitDirectory),
              version == rawHead.aggregateVersion else {
            return nil
        }
        let commit = goal.commits.appendingPathComponent(rawHead.commitDirectory, isDirectory: true)
        guard fileManager.fileExists(atPath: commit.path) else { return nil }
        let metadataHash: String
        do { metadataHash = try metadataCommitHash(commit) }
        catch { try rethrowTransient(error); return commit }
        let authoritativeHead = PlanningPersistenceHead(
            storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion,
            goalId: goalId,
            aggregateVersion: version,
            commitDirectory: rawHead.commitDirectory,
            commitHash: metadataHash
        )
        do {
            _ = try validateCommitDirectory(
                commit,
                expectedHead: authoritativeHead,
                goalId: goalId,
                validateParentsIn: goal
            )
            return nil
        } catch {
            try rethrowTransient(error)
            return commit
        }
    }
    private func validateCommitDirectory(
        _ directory: URL,
        expectedHead: PlanningPersistenceHead,
        goalId: String,
        validateParentsIn goal: GoalLocation,
        requiresCanonicalDirectoryName: Bool = true
    ) throws -> ValidatedCommit {
        var head = expectedHead
        var location = directory
        var newest: ValidatedCommit?
        while true {
            let current = try validateSingleCommit(
                location,
                expectedHead: head,
                goalId: goalId,
                requiresCanonicalDirectoryName: newest == nil ? requiresCanonicalDirectoryName : true
            )
            if newest == nil { newest = current }
            guard let parentVersion = current.metadata.parentAggregateVersion,
                  let parentHash = current.metadata.parentCommitHash else { break }
            let parentDirectory = try PlanningPersistenceEncoding.commitDirectory(for: parentVersion)
            head = PlanningPersistenceHead(
                storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion,
                goalId: goalId,
                aggregateVersion: parentVersion,
                commitDirectory: parentDirectory,
                commitHash: parentHash
            )
            location = goal.commits.appendingPathComponent(parentDirectory, isDirectory: true)
        }
        guard let newest else { throw persistenceError(.storeCorrupted, goalId: goalId) }
        return newest
    }
    private func validateSingleCommit(
        _ directory: URL,
        expectedHead: PlanningPersistenceHead,
        goalId: String,
        requiresCanonicalDirectoryName: Bool
    ) throws -> ValidatedCommit {
        try PlanningPersistenceValidator.validateHead(expectedHead, goalId: goalId)
        guard !requiresCanonicalDirectoryName || directory.lastPathComponent == expectedHead.commitDirectory else {
            throw persistenceError(.integrityMismatch, goalId: goalId)
        }
        let aggregateBytes = try readData(directory.appendingPathComponent("aggregate.json"), maxBytes: PlanningPersistenceValidator.maximumAggregateBytes)
        let eventBytes = try readData(directory.appendingPathComponent("events.jsonl"), maxBytes: Self.eventDeltaMaxBytes)
        let metadataBytes = try readData(directory.appendingPathComponent("metadata.json"), maxBytes: Self.descriptorMaxBytes)
        let aggregate = try JSONDecoder().decode(PlanningContractAggregate.self, from: aggregateBytes)
        let metadata = try JSONDecoder().decode(PlanningPersistenceMetadata.self, from: metadataBytes)
        guard try PlanningPersistenceEncoding.encodeJSON(metadata) == metadataBytes else {
            throw persistenceError(.integrityMismatch, goalId: goalId)
        }
        try PlanningPersistenceValidator.validateAggregate(
            aggregate,
            exactBytes: aggregateBytes,
            targetVersion: expectedHead.aggregateVersion
        )
        let storedVersion = metadata.parentAggregateVersion ?? 0
        let range = try PlanningPersistenceValidator.validateEventDelta(
            exactBytes: eventBytes,
            goalId: goalId,
            storedVersion: storedVersion,
            targetVersion: expectedHead.aggregateVersion
        )
        try PlanningPersistenceValidator.validateHash(metadata.aggregateHash, exactBytes: aggregateBytes)
        try PlanningPersistenceValidator.validateHash(metadata.eventDeltaHash, exactBytes: eventBytes)
        let hasValidParent: Bool
        if expectedHead.aggregateVersion == 1 {
            hasValidParent = metadata.parentAggregateVersion == nil && metadata.parentCommitHash == nil
        } else {
            hasValidParent = metadata.parentAggregateVersion == expectedHead.aggregateVersion - 1
                && metadata.parentCommitHash != nil
        }
        guard metadata.storageFormatVersion == expectedHead.storageFormatVersion,
              metadata.schemaVersion == aggregate.schemaVersion,
              aggregate.id == goalId,
              metadata.goalId == goalId,
              metadata.aggregateVersion == expectedHead.aggregateVersion,
              metadata.commitHash == expectedHead.commitHash,
              metadata.eventVersionStart == range.start,
              metadata.eventVersionEnd == range.end,
              metadata.normalizedText == aggregate.goal.normalizedText,
              metadata.goalStatus == aggregate.goal.status,
              metadata.updatedAt == aggregate.goal.updatedAt,
              PlanningPersistenceValidator.isExactISO8601(metadata.committedAt),
              hasValidParent else {
            throw persistenceError(.integrityMismatch, goalId: goalId)
        }
        let identity = CommitIdentity(metadata: metadata)
        let computed = PlanningPersistenceEncoding.sha256Hex(try PlanningPersistenceEncoding.encodeJSON(identity))
        guard computed == expectedHead.commitHash else {
            throw persistenceError(.integrityMismatch, goalId: goalId)
        }
        return ValidatedCommit(head: expectedHead, metadata: metadata, aggregate: aggregate)
    }
    private struct CommitIdentity: Encodable {
        let storageFormatVersion: Int
        let schemaVersion: String
        let goalId: String
        let targetAggregateVersion: Int
        let parentAggregateVersion: Int?
        let parentCommitHash: String?
        let aggregateHash: String
        let eventDeltaHash: String
        let eventVersionStart: Int
        let eventVersionEnd: Int
        let committedAt: String
        init(metadata: PlanningPersistenceMetadata) {
            storageFormatVersion = metadata.storageFormatVersion
            schemaVersion = metadata.schemaVersion
            goalId = metadata.goalId
            targetAggregateVersion = metadata.aggregateVersion
            parentAggregateVersion = metadata.parentAggregateVersion
            parentCommitHash = metadata.parentCommitHash
            aggregateHash = metadata.aggregateHash
            eventDeltaHash = metadata.eventDeltaHash
            eventVersionStart = metadata.eventVersionStart
            eventVersionEnd = metadata.eventVersionEnd
            committedAt = metadata.committedAt
        }
    }
    private func preflightVersions(_ request: PlanningSaveRequest, storedHead: PlanningPersistenceHead?) throws -> Int {
        let storedVersion = storedHead?.aggregateVersion ?? 0
        guard request.expectedStoredVersion >= 0 else { throw persistenceError(.aggregateInvalid) }
        guard request.expectedStoredVersion == storedVersion else {
            throw versionConflict(request.aggregate.id, expected: request.expectedStoredVersion, actual: storedVersion)
        }
        let expectedTarget = storedVersion + 1
        guard request.aggregate.aggregateVersion == expectedTarget else {
            throw versionConflict(request.aggregate.id, expected: expectedTarget, actual: request.aggregate.aggregateVersion)
        }
        return storedVersion
    }
    private func versionConflict(_ goalId: String, expected: Int, actual: Int) -> PlanningPersistenceError {
        PlanningPersistenceError(code: .versionConflict, context: PlanningPersistenceSafeContext(
            goalId: goalId, artifactId: nil, expectedVersion: max(0, expected),
            actualVersion: max(0, actual), recoveredFromVersion: nil
        ))
    }
    private func extractEventDelta(_ events: [PlanningJSONValue], after stored: Int, through target: Int) throws -> [PlanningJSONValue] {
        let selected = events.filter { event in
            guard case let .object(object) = event,
                  case let .number(raw)? = object["aggregateVersion"],
                  raw.isFinite, raw.rounded() == raw else { return false }
            return raw > Double(stored) && raw <= Double(target)
        }
        guard !selected.isEmpty else { throw persistenceError(.eventSequenceInvalid) }
        return selected
    }
    private func commitInventory(_ commits: URL) throws -> (valid: [URL], corrupt: [URL]) {
        guard fileManager.fileExists(atPath: commits.path) else { return ([], []) }
        let artifacts = try directoryURLs(commits, keys: [.isDirectoryKey])
        var valid: [URL] = []
        var corrupt: [URL] = []
        for artifact in artifacts {
            let isDirectory = try isDirectory(artifact)
            if isDirectory, (try? commitVersion(artifact.lastPathComponent)) != nil {
                valid.append(artifact)
            } else {
                corrupt.append(artifact)
            }
        }
        valid.sort {
            (try? commitVersion($0.lastPathComponent)) ?? 0
                > (try? commitVersion($1.lastPathComponent)) ?? 0
        }
        return (valid, corrupt)
    }
    private func commitVersion(_ component: String) throws -> Int {
        guard component.range(of: PlanningPersistenceKnowledge.commitDirectoryPattern, options: .regularExpression) != nil,
              let value = Int(component.dropFirst()),
              (1...PlanningPersistenceEncoding.maximumCommitVersion).contains(value),
              try PlanningPersistenceEncoding.commitDirectory(for: value) == component else {
            throw persistenceError(.encodingFailed)
        }
        return value
    }
    private func metadataCommitHash(_ directory: URL) throws -> String {
        let bytes = try readData(directory.appendingPathComponent("metadata.json"), maxBytes: Self.descriptorMaxBytes)
        return try JSONDecoder().decode(PlanningPersistenceMetadata.self, from: bytes).commitHash
    }
    private func updateIndex(with entry: PlanningPersistenceIndexEntry, transaction: String) throws {
        try failureHook(.beforeIndexReplace)
        let current = fileManager.fileExists(atPath: indexURL.path)
            ? try PlanningPersistenceIndexCodec.decode(readData(indexURL, maxBytes: Self.descriptorMaxBytes))
            : PlanningPersistenceIndex(storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion, entries: [])
        var entries = current.entries.filter { $0.goalId != entry.goalId }
        entries.append(entry)
        entries = try PlanningPersistenceIndexCodec.sortedEntries(entries)
        try writeIndex(PlanningPersistenceIndex(storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion, entries: entries), transaction: transaction)
        try failureHook(.afterIndexReplace)
    }
    private func rebuildIndex(transaction: String) throws {
        try quarantineCorruptIndexArtifacts()
        let goals = rootURL.appendingPathComponent("goals", isDirectory: true)
        let directories = try directoryURLs(goals, keys: [.isDirectoryKey])
        try validateRootGoalMarkers(directories)
        var entries: [PlanningPersistenceIndexEntry] = []
        for directory in directories {
            guard try isDirectory(directory),
                  let goalId = try? PlanningPersistenceEncoding.decodeGoalPathComponent(directory.lastPathComponent) else {
                try quarantineRootArtifact(directory, label: "goal-directory")
                throw persistenceError(.storeCorrupted)
            }
            let goal = try goalLocation(goalId)
            let commit: ValidatedCommit
            do {
                if try cleanRetryableGoal(goalId: goalId, goal: goal) { continue }
                commit = try resolve(goalId: goalId, goal: goal, repair: false).commit
            }
            catch { try handleGoalResolutionFailure(error, directory: directory) }
            entries.append(indexEntry(from: commit.metadata))
        }
        entries = try PlanningPersistenceIndexCodec.sortedEntries(entries)
        try writeIndex(PlanningPersistenceIndex(storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion, entries: entries), transaction: transaction)
    }
    private func handleGoalResolutionFailure(_ error: Error, directory: URL) throws -> Never {
        guard let failure = error as? PlanningPersistenceError else { throw persistenceError(.ioOperationFailed) }
        switch failure.code {
        case .aggregateInvalid, .eventSequenceInvalid, .unsupportedSchemaVersion,
             .encodingFailed, .integrityMismatch, .storeCorrupted:
            try quarantineRootArtifact(directory, label: "goal-directory")
            throw persistenceError(.storeCorrupted)
        default: throw failure
        }
    }
    private func cleanRetryableGoal(goalId: String, goal: GoalLocation) throws -> Bool {
        guard try resolveForSave(goalId: goalId, goal: goal) == nil else { return false }
        _ = try quarantineOrphanStaging(goal)
        _ = try quarantineGoalPointerTemporaries(goal)
        return true
    }
    private func quarantineCorruptIndexArtifacts() throws {
        for (url, label) in [(indexURL, "index"), (backupIndexURL, "index-backup")] {
            guard fileManager.fileExists(atPath: url.path) else { continue }
            do {
                _ = try PlanningPersistenceIndexCodec.decode(readData(url, maxBytes: Self.descriptorMaxBytes))
            } catch {
                try rethrowTransient(error)
                try quarantineRootArtifact(url, label: label)
            }
        }
    }
    private func writeIndex(_ index: PlanningPersistenceIndex, transaction: String) throws {
        let bytes = try PlanningPersistenceIndexCodec.encode(index)
        if fileManager.fileExists(atPath: indexURL.path) {
            let existing = try readData(indexURL, maxBytes: Self.descriptorMaxBytes)
            try replaceProtected(existing, at: backupIndexURL, temporaryName: ".index.backup.tmp-\(transaction)")
        }
        try replaceProtected(bytes, at: indexURL, temporaryName: ".index.tmp-\(transaction)")
    }
    private func indexEntry(from metadata: PlanningPersistenceMetadata) -> PlanningPersistenceIndexEntry {
        PlanningPersistenceIndexEntry(
            goalId: metadata.goalId,
            aggregateVersion: metadata.aggregateVersion,
            commitDirectory: String(format: "v%08d", metadata.aggregateVersion),
            commitHash: metadata.commitHash,
            normalizedText: metadata.normalizedText,
            goalStatus: metadata.goalStatus,
            updatedAt: metadata.updatedAt
        )
    }
    private func quarantineOrphanStaging(_ goal: GoalLocation) throws -> [String] {
        guard fileManager.fileExists(atPath: goal.staging.path) else { return [] }
        let items = try directoryURLs(goal.staging)
        return try items.map { try quarantine(goal: goal, source: $0, label: "orphan-staging") }
    }
    private func quarantineGoalPointerTemporaries(_ goal: GoalLocation) throws -> [String] {
        guard fileManager.fileExists(atPath: goal.root.path) else { return [] }
        let temporaries = try directoryURLs(goal.root)
            .filter { $0.lastPathComponent.hasPrefix(".HEAD") && $0.lastPathComponent.contains(".tmp-") }
        return try temporaries.map { try quarantine(goal: goal, source: $0, label: "orphan-head") }
    }
    private func quarantineRootPointerTemporaries() throws {
        guard fileManager.fileExists(atPath: rootURL.path) else { return }
        let temporaries = try directoryURLs(rootURL)
            .filter { $0.lastPathComponent.hasPrefix(".index") && $0.lastPathComponent.contains(".tmp-") }
        for temporary in temporaries {
            try quarantineRootArtifact(temporary, label: "orphan-index")
        }
    }
    private func quarantine(goal: GoalLocation, source: URL, label: String) throws -> String {
        try createProtectedDirectory(goal.quarantine)
        var attempt = 0
        let prefix = ["orphan-staging", "orphan-head"].contains(label) ? "retryable" : "artifact"
        var name = opaqueQuarantineName(prefix: prefix, attempt: attempt)
        var destination = goal.quarantine.appendingPathComponent(name, isDirectory: true)
        while fileManager.fileExists(atPath: destination.path) {
            attempt += 1
            name = opaqueQuarantineName(prefix: prefix, attempt: attempt)
            destination = goal.quarantine.appendingPathComponent(name, isDirectory: true)
        }
        try fileManager.moveItem(at: source, to: destination)
        try protectTree(destination)
        return "quarantine/\(name)"
    }
    private func quarantineRootArtifact(_ source: URL, label: String) throws {
        let quarantine = rootURL.appendingPathComponent("quarantine", isDirectory: true)
        try createProtectedDirectory(quarantine)
        let prefix = label == "goal-directory"
            ? "unrecoverable-goal-\(goalTombstoneKey(source.lastPathComponent))" : "artifact"
        var attempt = 0
        var destination = quarantine.appendingPathComponent(opaqueQuarantineName(prefix: prefix, attempt: attempt))
        while fileManager.fileExists(atPath: destination.path) {
            attempt += 1
            destination = quarantine.appendingPathComponent(opaqueQuarantineName(prefix: prefix, attempt: attempt))
        }
        try fileManager.moveItem(at: source, to: destination)
        try protectTree(destination)
    }
    private func opaqueQuarantineName(prefix: String, attempt: Int) -> String {
        let entropy = Data("\(isoTimeProvider())|\(transactionIDProvider())|\(attempt)".utf8)
        return "\(prefix)-\(PlanningPersistenceEncoding.sha256Hex(entropy).prefix(24))"
    }
    private func hasGoalMarker(_ kind: String, goal: GoalLocation) throws -> Bool {
        let marker = "\(kind)-goal-\(goalTombstoneKey(goal.root.lastPathComponent))"
        return try directoryNames(rootURL.appendingPathComponent("quarantine"))
            .contains { $0 == marker || $0.hasPrefix("\(marker)-") }
    }
    private func validateRootGoalMarkers(_ goals: [URL]) throws {
        let names = try directoryNames(rootURL.appendingPathComponent("quarantine"))
        let prefix = "committed-goal-"
        let present = Set(goals.map { goalTombstoneKey($0.lastPathComponent) })
        guard !names.contains(where: { $0.hasPrefix("unrecoverable-goal-") }),
              names.filter({ $0.hasPrefix(prefix) }).allSatisfy({ present.contains(String($0.dropFirst(prefix.count))) }) else {
            throw persistenceError(.storeCorrupted)
        }
    }
    private func updateGoalMarker(_ goal: GoalLocation, committed: Bool) throws {
        let key = goalTombstoneKey(goal.root.lastPathComponent)
        let retry = rootURL.appendingPathComponent("quarantine/retryable-goal-\(key)")
        if !committed {
            if fileManager.fileExists(atPath: retry.path) { try applyProtection(to: retry) }
            else { try writeProtected(Data(), to: retry) }
            return
        }
        let durable = rootURL.appendingPathComponent("quarantine/committed-goal-\(key)")
        guard fileManager.fileExists(atPath: retry.path) else { return }
        if fileManager.fileExists(atPath: durable.path) {
            try quarantineRootArtifact(retry, label: "retry-marker")
        } else {
            try fileManager.moveItem(at: retry, to: durable)
            try applyProtection(to: durable)
        }
    }
    private func goalTombstoneKey(_ component: String) -> String { String(PlanningPersistenceEncoding.sha256Hex(Data(component.utf8)).prefix(16)) }
    // Head, metadata, and rebuildable index descriptors share a defensive 16 MiB cap.
    private nonisolated static let descriptorMaxBytes = 16_777_216
    private nonisolated static let eventDeltaMaxBytes = PlanningPersistenceValidator.maximumEventBytes + 1
    private func readData(_ url: URL, maxBytes: Int) throws -> Data {
        let values: URLResourceValues
        do { values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]) }
        catch let error as CocoaError where [.fileNoSuchFile, .fileReadNoSuchFile].contains(error.code) {
            throw persistenceError(.integrityMismatch)
        } catch { throw persistenceError(.ioOperationFailed) }
        guard values.isRegularFile == true, let size = values.fileSize, size <= maxBytes else {
            throw persistenceError(.integrityMismatch)
        }
        let data: Data
        do { data = try Data(contentsOf: url) }
        catch let error as CocoaError where [.fileNoSuchFile, .fileReadNoSuchFile].contains(error.code) {
            throw persistenceError(.integrityMismatch)
        } catch { throw persistenceError(.ioOperationFailed) }
        guard data.count <= maxBytes else { throw persistenceError(.integrityMismatch) }
        return data
    }
    private func directoryURLs(_ url: URL, keys: [URLResourceKey] = []) throws -> [URL] {
        guard fileManager.fileExists(atPath: url.path) else { return [] }
        do { return try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: keys) }
        catch let error as CocoaError where error.code == .fileNoSuchFile { return [] }
        catch { throw persistenceError(.ioOperationFailed) }
    }
    private func directoryNames(_ url: URL) throws -> [String] { try directoryURLs(url).map(\.lastPathComponent) }
    private func isDirectory(_ url: URL) throws -> Bool {
        do { return try url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true }
        catch { throw persistenceError(.ioOperationFailed) }
    }
    private func rethrowTransient(_ error: Error) throws {
        guard let failure = error as? PlanningPersistenceError else { return }
        if failure.code == .ioOperationFailed || failure.code == .fileProtectionFailed { throw failure }
    }
    private func createProtectedDirectory(_ url: URL) throws {
        do {
            try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        } catch {
            throw persistenceError(.ioOperationFailed)
        }
        try applyProtection(to: url)
    }
    private func writeProtected(_ data: Data, to url: URL) throws {
        do {
            try data.write(to: url, options: .withoutOverwriting)
        } catch {
            throw persistenceError(.ioOperationFailed)
        }
        try applyProtection(to: url)
    }
    private func replaceProtected(_ data: Data, at destination: URL, temporaryName: String) throws {
        let temporary = destination.deletingLastPathComponent().appendingPathComponent(temporaryName)
        if fileManager.fileExists(atPath: temporary.path) {
            try quarantineRootArtifact(temporary, label: "orphan-pointer")
        }
        do {
            try data.write(to: temporary, options: .withoutOverwriting)
        } catch {
            throw persistenceError(.ioOperationFailed)
        }
        try applyProtection(to: temporary)
        do {
            if fileManager.fileExists(atPath: destination.path) {
                _ = try fileManager.replaceItemAt(destination, withItemAt: temporary)
            } else {
                try fileManager.moveItem(at: temporary, to: destination)
            }
        } catch {
            throw persistenceError(.ioOperationFailed)
        }
        try applyProtection(to: destination)
    }
    private func protectTree(_ url: URL) throws {
        do {
            try protectionHook(url)
            if let enumerator = fileManager.enumerator(at: url, includingPropertiesForKeys: nil) {
                for case let child as URL in enumerator { try protectionHook(child) }
            }
        } catch {
            throw persistenceError(.fileProtectionFailed)
        }
    }
    private func applyProtection(to url: URL) throws {
        do {
            try protectionHook(url)
        } catch {
            throw persistenceError(.fileProtectionFailed)
        }
    }
    private func safeTransactionID(_ value: String) throws -> String {
        guard !value.isEmpty, value.range(of: "^[A-Za-z0-9_~-]+$", options: .regularExpression) != nil else {
            throw persistenceError(.encodingFailed)
        }
        return value
    }
    private func warning(_ code: PlanningPersistenceWarningCode, goalId: String? = nil, recoveredVersion: Int? = nil) -> PlanningPersistenceWarning {
        PlanningPersistenceWarning(code: code,
            context: PlanningPersistenceSafeContext(
                goalId: goalId,
                artifactId: nil,
                expectedVersion: nil,
                actualVersion: nil,
                recoveredFromVersion: recoveredVersion
            )
        )
    }
    private func deduplicated(_ warnings: [PlanningPersistenceWarning]) -> [PlanningPersistenceWarning] {
        warnings.reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }
    private func persistenceError(_ code: PlanningPersistenceErrorCode, goalId: String? = nil) -> PlanningPersistenceError {
        PlanningPersistenceError(code: code,
            context: goalId.map {
                PlanningPersistenceSafeContext(
                    goalId: $0,
                    artifactId: nil,
                    expectedVersion: nil,
                    actualVersion: nil,
                    recoveredFromVersion: nil
                )
            }
        )
    }
    private static func productionRootURL() -> URL {
        let applicationSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return applicationSupport.appendingPathComponent("Planning", isDirectory: true)
            .appendingPathComponent("v1", isDirectory: true)
    }
    private nonisolated static func currentISOTime() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: Date())
    }
}
