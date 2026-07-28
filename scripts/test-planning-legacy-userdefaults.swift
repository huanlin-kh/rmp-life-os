import Foundation

private struct TestFailure: Error, CustomStringConvertible { let description: String }
private struct TestSummary: Codable {
  let casesPassed: Int
  let checksPassed: Int
  let failures: [String]
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
  guard condition() else { throw TestFailure(description: message) }
}

private actor DataSourceDouble: PlanningLegacyUserDefaultsDataSource {
  private let value: Data?
  private var reads = 0

  init(_ value: Data?) { self.value = value }

  func expeditionBlueprintData() async -> Data? {
    reads += 1
    return value
  }

  func readCount() -> Int { reads }
}

private func stage(
  _ id: String, _ title: String, dependsOn: [String] = [],
  covered: [String] = []
) -> [String: Any] {
  return [
    "id": id, "title": title, "summary": "Summary \(title)",
    "stateBefore": "Before \(title)", "stateAfter": "After \(title)",
    "goalContribution": "Contribution \(title)",
    "entryEvidence": [["id": "entry-\(id)", "text": "Entry \(title)"]],
    "completionEvidence": [["id": "done-\(id)", "text": "Done \(title)"]],
    "coveredSuccessEvidence": covered, "dependsOn": dependsOn,
    "canRunInParallelWith": [],
  ]
}

private func architecture(
  duplicateCurrentTitle: Bool = false,
  stageCount: Int = 3
) -> [String: Any] {
  let baseTitles = ["Foundation", "Delivery", "Scale", "Operate", "Expand", "Optimize", "Renew", "Sustain"]
  let stages = (0..<stageCount).map { index in
    stage(
      "stage-\(index + 1)",
      index == 1 && duplicateCurrentTitle ? "Foundation" : baseTitles[index],
      dependsOn: index == 0 ? [] : ["stage-\(index)"],
      covered: index == 0 ? ["Three verified releases"] : [])
  }
  return [
    "goalUnderstanding": [
      "originalGoal": "Ship the product", "normalizedGoal": "ship the product",
      "successDefinition": "Three verified releases", "deadline": "2026-12-31",
    ],
    "pathArchitecture": ["pathType": "linear", "reason": "Ordered", "confidence": 0.9],
    "stages": stages,
    "tracks": [],
    "loopRules": [
      "enabled": false, "loopStartStageId": "", "feedbackStageId": "",
      "replanCondition": "",
    ],
    "summaryPath": [
      ["id": "summary-1", "title": "基础确认", "summary": "确认基础能力证据",
       "sourceStageIds": ["stage-1"], "evidenceIds": ["done-stage-1"]],
      ["id": "summary-2", "title": "交付验证", "summary": "完成首轮交付验证",
       "sourceStageIds": ["stage-2"], "evidenceIds": ["done-stage-2"]],
      ["id": "summary-3", "title": "规模稳定", "summary": "建立稳定扩展机制",
       "sourceStageIds": ["stage-3"], "evidenceIds": ["done-stage-3"]],
    ],
    "positioningSeeds": [[
      "stageId": "stage-1", "questionIntent": "Locate foundation progress",
      "evidenceDimensions": ["artifact", "verification"],
    ]],
    "warnings": [],
  ]
}

private func profile() -> [String: Any] {
  [
    "originalGoal": "Ship the product", "normalizedGoal": "ship the product",
    "goalDomain": "product", "intendedOutcome": "A released product",
    "applicationContext": "Closed beta", "successEvidence": ["Three verified releases"],
    "deadline": "2026-12-31", "resolvedDimensions": [
      "intendedOutcome", "applicationContext", "successEvidence",
    ], "questionCount": 2,
  ]
}

private func fullSnapshot(
  duplicateCurrentTitle: Bool = false,
  stageCount: Int = 3,
  levelTitle: String = "Foundation",
  levelDetail: String = "Build the foundation",
  generatedLevels: [[String: Any]]? = nil
) -> [String: Any] {
  let architectureValue = architecture(
    duplicateCurrentTitle: duplicateCurrentTitle, stageCount: stageCount)
  let path = (architectureValue["stages"] as! [[String: Any]]).map { $0["title"] as! String }
  return [
    "customDisplayName": "Product expedition", "ultimateGoal": "Ship the product",
    "pathMilestones": path,
    "goalPathArchitecture": architectureValue,
    "goalReadinessProfile": profile(), "goalFingerprint": String(repeating: "a", count: 64),
    "startingPointPosition": [
      "currentMilestone": "Foundation", "completed": [],
      "uncompleted": ["Foundation", "Delivery", "Scale"], "confidence": 0.91,
    ],
    "generatedLevels": generatedLevels ?? [[
      "order": 1, "title": levelTitle, "detail": levelDetail, "estimatedMinutes": 45,
      "milestoneSteps": ["Specify scope", "Build slice", "Verify evidence"],
    ]],
    "levelsGeneratedAt": 1_721_600_000.0,
  ]
}

private func root(_ expedition: [String: Any]?, includeOther: Bool = false) throws -> Data {
  var territories: [String: Any] = [:]
  if let expedition { territories["远征"] = expedition }
  if includeOther { territories["任务拆解"] = fullSnapshot() }
  return try JSONSerialization.data(
    withJSONObject: ["territories": territories], options: [.sortedKeys])
}

private func mapped(_ result: PlanningLegacyUserDefaultsMapping) throws
  -> (PlanningSwiftDataSourceDescriptor, PlanningContractAggregate)
{
  guard case let .mapped(descriptor, aggregate) = result else {
    throw TestFailure(description: "expected mapped, got \(result)")
  }
  return (descriptor, aggregate)
}

private func dynamicString(_ value: PlanningJSONValue, _ key: String) -> String? {
  guard case let .object(object) = value, case let .string(result)? = object[key] else { return nil }
  return result
}

private func foundationObject(_ value: PlanningJSONValue) throws -> Any {
  try JSONSerialization.jsonObject(with: JSONEncoder().encode(value))
}

private func unavailable(_ snapshot: [String: Any]) async throws -> Bool {
  let result = await PlanningLegacyUserDefaultsSource(
    dataSource: DataSourceDouble(try? root(snapshot))).scan()
  guard case .unavailable = result else { return false }
  return true
}

private func runCases() async -> TestSummary {
  var casesPassed = 0
  var checksPassed = 0
  var failures: [String] = []
  func run(_ name: String, _ body: () async throws -> Void) async {
    do { try await body(); casesPassed += 1 }
    catch { failures.append("\(name): \(error)") }
  }
  func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    try require(condition(), message); checksPassed += 1
  }

  await run("first import maps accepted expedition data") {
    let source = DataSourceDouble(try root(fullSnapshot()))
    let value = try mapped(await PlanningLegacyUserDefaultsSource(dataSource: source).scan())
    try PlanningSwiftDataCodec.validateAggregateBoundary(value.1)
    let validation = PlanningSwiftDataMigrationContractValidator.validateImportRequest(
      PlanningSwiftDataImportRequest(
        schemaVersion: "1.0.0", migrationId: "test:first-import", source: value.0,
        aggregate: value.1, expectedDestinationFingerprint: value.0.sourceFingerprint,
        rowOwnershipField: "migrationId"))
    try check(validation.ok, "mapped aggregate and descriptor are Contract-valid: \(validation.errors)")
    try check(value.0.sourceKind == .userDefaultsExpedition, "source kind")
    try check(value.1.goal.status == .active, "positioned goal is active")
    try check(value.1.stages.count == 3 && value.1.stages.first?.id == "stage-1", "architecture stages mapped")
    try check(value.1.positioningSessions.first?.currentStageId == "stage-1", "position mapped")
    try check(
      value.1.quests.isEmpty && value.1.milestones.isEmpty && value.1.steps.isEmpty
        && value.1.todayActionLinks.isEmpty,
      "legacy UI projections do not invent formal generated hierarchy or links")
    let fileSemanticIdentity = try PlanningLegacyFileSource.semanticIdentity(for: value.1)
    try check(
      value.0.semanticIdentity == fileSemanticIdentity,
      "UserDefaults and File sources use the same semantic identity algorithm")
    let reads = await source.readCount()
    try check(reads == 1, "source read exactly once")

    let scopedData = try JSONSerialization.data(withJSONObject: [
      "territories": ["远征": fullSnapshot(), "任务拆解": "not-a-snapshot"],
    ], options: [.sortedKeys])
    let scoped = try mapped(await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(scopedData)).scan())
    try check(scoped.1.goal.normalizedText == "ship the product", "bad other territory is ignored")

    for count in [7, 8] {
      let accepted = try mapped(await PlanningLegacyUserDefaultsSource(
        dataSource: DataSourceDouble(try root(fullSnapshot(stageCount: count)))).scan())
      try check(accepted.1.stages.count == count, "official validator accepts \(count)-stage architecture")
    }
  }


  await run("accepted raw payload is preserved and fingerprinted") {
    let original = fullSnapshot()
    let value = try mapped(await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try root(original))).scan())
    let audit = value.1.roadmapVersions.first!.snapshot
    try check(audit["legacyAuditVersion"] == .string("1.0.0"), "audit envelope versioned")
    let rawArchitecture = try foundationObject(audit["goalPathArchitecture"]!) as! [String: Any]
    let rawReadiness = try foundationObject(audit["goalReadinessProfile"]!) as! [String: Any]
    let rawPosition = try foundationObject(audit["startingPointCurrentPosition"]!) as! [String: Any]
    let expectedArchitecture = original["goalPathArchitecture"] as! [String: Any]
    let expectedReadiness = original["goalReadinessProfile"] as! [String: Any]
    let expectedPosition = original["startingPointPosition"] as! [String: Any]
    try check(
      NSDictionary(dictionary: rawArchitecture).isEqual(to: expectedArchitecture),
      "raw GoalPathArchitecture is lossless")
    try check(
      NSDictionary(dictionary: rawReadiness).isEqual(to: expectedReadiness),
      "raw GoalReadinessProfile is lossless")
    try check(
      NSDictionary(dictionary: rawPosition).isEqual(to: expectedPosition),
      "raw StartingPointCurrentPosition is lossless")

    var mutations: [[String: Any]] = []
    var covered = original
    var coveredArchitecture = covered["goalPathArchitecture"] as! [String: Any]
    var coveredStages = coveredArchitecture["stages"] as! [[String: Any]]
    coveredStages[0]["coveredSuccessEvidence"] = [
      "Three verified releases", "Changed covered evidence",
    ]
    coveredArchitecture["stages"] = coveredStages; covered["goalPathArchitecture"] = coveredArchitecture
    mutations.append(covered)
    var summary = original
    var summaryArchitecture = summary["goalPathArchitecture"] as! [String: Any]
    var summaryPath = summaryArchitecture["summaryPath"] as! [[String: Any]]
    summaryPath[0]["summary"] = "修改后的摘要证据"
    summaryArchitecture["summaryPath"] = summaryPath; summary["goalPathArchitecture"] = summaryArchitecture
    mutations.append(summary)
    var seed = original
    var seedArchitecture = seed["goalPathArchitecture"] as! [String: Any]
    var seeds = seedArchitecture["positioningSeeds"] as! [[String: Any]]
    seeds[0]["questionIntent"] = "Changed positioning intent"
    seedArchitecture["positioningSeeds"] = seeds; seed["goalPathArchitecture"] = seedArchitecture
    mutations.append(seed)
    for field in ["goalDomain", "intendedOutcome", "applicationContext", "questionCount"] {
      var changed = original
      var readiness = changed["goalReadinessProfile"] as! [String: Any]
      readiness[field] = field == "questionCount" ? 3 : "changed-\(field)"
      changed["goalReadinessProfile"] = readiness
      mutations.append(changed)
    }
    var resolved = original
    var readiness = resolved["goalReadinessProfile"] as! [String: Any]
    readiness["resolvedDimensions"] = ["intendedOutcome"]
    resolved["goalReadinessProfile"] = readiness; mutations.append(resolved)
    for mutation in mutations {
      let changed = try mapped(await PlanningLegacyUserDefaultsSource(
        dataSource: DataSourceDouble(try root(mutation))).scan())
      try check(
        changed.0.sourceFingerprint != value.0.sourceFingerprint,
        "every accepted raw field participates in source fingerprint")
    }
  }

  await run("optional old fields remain importable") {
    let old: [String: Any] = ["ultimateGoal": "Old expedition", "pathMilestones": []]
    let value = try mapped(
      await PlanningLegacyUserDefaultsSource(dataSource: DataSourceDouble(try root(old))).scan())
    try PlanningSwiftDataCodec.validateAggregateBoundary(value.1)
    try check(value.1.goal.originalText == "Old expedition", "old goal retained")
    try check(value.1.roadmaps.isEmpty && value.1.positioningSessions.isEmpty, "missing optional structures omitted")
    try check(value.1.goal.status == .analyzing, "old snapshot remains resumable")

    var levelWithoutSteps = fullSnapshot()
    var levels = levelWithoutSteps["generatedLevels"] as! [[String: Any]]
    levels[0].removeValue(forKey: "milestoneSteps")
    levelWithoutSteps["generatedLevels"] = levels
    let partial = try mapped(await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try root(levelWithoutSteps))).scan())
    try check(
      partial.1.quests.isEmpty && partial.1.milestones.isEmpty && partial.1.steps.isEmpty
        && partial.1.todayActionLinks.isEmpty,
      "legacy generated data remains audit-only even when explicit UI steps exist or are absent")
  }

  await run("corrupt root is unavailable") {
    let result = await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(Data("not-json".utf8))).scan()
    guard case .unavailable(.corruptRoot) = result else {
      throw TestFailure(description: "expected corrupt-root unavailable")
    }
    try check(true, "corrupt root classified")
  }

  await run("deterministic IDs are stable") {
    let data = try root(fullSnapshot())
    let first = try mapped(await PlanningLegacyUserDefaultsSource(dataSource: DataSourceDouble(data)).scan())
    let second = try mapped(await PlanningLegacyUserDefaultsSource(dataSource: DataSourceDouble(data)).scan())
    try check(first.1.id == second.1.id, "Goal ID stable")
    try check(first.1.roadmaps.map(\.id) == second.1.roadmaps.map(\.id), "Roadmap IDs stable")
    try check(first.1.stages.map(\.id) == second.1.stages.map(\.id), "Stage IDs stable")

    var caseVariant = fullSnapshot()
    var position = caseVariant["startingPointPosition"] as! [String: Any]
    position["currentMilestone"] = "  foundation  "
    caseVariant["startingPointPosition"] = position
    let normalized = try mapped(await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try root(caseVariant))).scan())
    try check(
      normalized.1.positioningSessions.first?.currentStageId == "stage-1",
      "title matching uses deterministic trim/case normalization")

    var seedA = fullSnapshot(); var profileA = seedA["goalReadinessProfile"] as! [String: Any]
    profileA["normalizedGoal"] = "a|b"; seedA["goalReadinessProfile"] = profileA
    seedA["goalFingerprint"] = "c"
    var seedB = fullSnapshot(); var profileB = seedB["goalReadinessProfile"] as! [String: Any]
    profileB["normalizedGoal"] = "a"; seedB["goalReadinessProfile"] = profileB
    seedB["goalFingerprint"] = "b|c"
    let collisionA = try mapped(await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try root(seedA))).scan())
    let collisionB = try mapped(await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try root(seedB))).scan())
    try check(collisionA.1.id != collisionB.1.id, "canonical identity seed resists delimiter collision")
  }

  await run("ambiguous current milestone title conflicts") {
    let result = await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try? root(fullSnapshot(duplicateCurrentTitle: true)))).scan()
    guard case let .conflict(reason) = result else {
      throw TestFailure(description: "expected mapping conflict")
    }
    try check(reason == .ambiguousMilestoneTitle("Foundation"), "explicit ambiguous title")

    var unknownPosition = fullSnapshot()
    var position = unknownPosition["startingPointPosition"] as! [String: Any]
    position["completed"] = ["Unknown legacy milestone"]
    unknownPosition["startingPointPosition"] = position
    let unknownResult = await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try? root(unknownPosition))).scan()
    guard case .unavailable(.invalidMappedAggregate) = unknownResult else {
      throw TestFailure(description: "unknown position title must be unavailable")
    }
    try check(true, "unknown position title is not silently discarded")
  }

  await run("gapped legacy Action candidates remain unverified and stable") {
    let levels: [[String: Any]] = [
      ["order": 7, "title": "Later", "detail": "Later detail", "estimatedMinutes": 20],
      ["order": 2, "title": "Earlier", "detail": "Earlier detail", "estimatedMinutes": 10],
    ]
    let first = try mapped(await PlanningLegacyUserDefaultsSource(dataSource: DataSourceDouble(
      try root(fullSnapshot(generatedLevels: levels)))).scan())
    var edited = levels
    edited[0]["title"] = "Renamed later"; edited[0]["detail"] = "Edited later detail"
    edited[1]["title"] = "Renamed earlier"; edited[1]["detail"] = "Edited earlier detail"
    let second = try mapped(await PlanningLegacyUserDefaultsSource(dataSource: DataSourceDouble(
      try root(fullSnapshot(generatedLevels: edited)))).scan())
    let firstEvidence = try foundationObject(
      first.1.roadmapVersions[0].snapshot["legacyActionTaskIds"]!) as! [[String: Any]]
    let secondEvidence = try foundationObject(
      second.1.roadmapVersions[0].snapshot["legacyActionTaskIds"]!) as! [[String: Any]]
    try check(firstEvidence.map { $0["levelOrder"] as! Int } == [2, 7], "candidate evidence sorted by gapped order")
    try check(
      firstEvidence.map { $0["taskItemId"] as! String }
        == ["远征-expedition-lv-2", "远征-expedition-lv-7"],
      "candidate IDs follow frozen order convention")
    try check(
      firstEvidence.allSatisfy { $0["verified"] as? Bool == false && $0["linked"] as? Bool == false },
      "candidate evidence is explicitly unverified and unlinked")
    try check(NSDictionary(dictionary: ["v": firstEvidence]).isEqual(to: ["v": secondEvidence]), "title edits preserve candidate IDs")
    try check(first.0.sourceFingerprint != second.0.sourceFingerprint, "raw title/detail edits change source fingerprint")
    try check(first.1.todayActionLinks.isEmpty && second.1.todayActionLinks.isEmpty, "candidate evidence is not a formal link")
  }

  await run("malformed accepted business fields are unavailable") {
    var invalids: [(String, [String: Any])] = []
    func withArchitecture(
      _ name: String, _ edit: (inout [String: Any]) -> Void
    ) {
      var snapshot = fullSnapshot(); var value = snapshot["goalPathArchitecture"] as! [String: Any]
      edit(&value); snapshot["goalPathArchitecture"] = value; invalids.append((name, snapshot))
    }
    withArchitecture("unknown path type") { architecture in
      var path = architecture["pathArchitecture"] as! [String: Any]
      path["pathType"] = "unknown"; architecture["pathArchitecture"] = path
    }
    withArchitecture("blank stage text") { architecture in
      var stages = architecture["stages"] as! [[String: Any]]
      stages[0]["summary"] = ""; architecture["stages"] = stages
    }
    withArchitecture("duplicate stage ID") { architecture in
      var stages = architecture["stages"] as! [[String: Any]]
      stages[1]["id"] = "stage-a"; architecture["stages"] = stages
    }
    withArchitecture("blank evidence") { architecture in
      var stages = architecture["stages"] as! [[String: Any]]
      stages[0]["entryEvidence"] = [["id": "entry-stage-a", "text": ""]]
      architecture["stages"] = stages
    }
    withArchitecture("dangling track") { architecture in
      architecture["tracks"] = [["id": "track-a", "title": "Track", "stageIds": ["missing"]]]
    }
    withArchitecture("dangling enabled loop") { architecture in
      architecture["loopRules"] = [
        "enabled": true, "loopStartStageId": "missing", "feedbackStageId": "stage-a",
        "replanCondition": "retry",
      ]
    }
    var badConfidence = fullSnapshot()
    var position = badConfidence["startingPointPosition"] as! [String: Any]
    position["confidence"] = 1.1; badConfidence["startingPointPosition"] = position
    invalids.append(("position confidence", badConfidence))
    var duplicateLevel = fullSnapshot()
    let levels = duplicateLevel["generatedLevels"] as! [[String: Any]]
    duplicateLevel["generatedLevels"] = [levels[0], levels[0]]
    invalids.append(("duplicate level order", duplicateLevel))
    var blankLevel = fullSnapshot(); var blankLevels = levels
    blankLevels[0]["detail"] = " "; blankLevel["generatedLevels"] = blankLevels
    invalids.append(("blank level detail", blankLevel))
    var duplicateSteps = fullSnapshot(); var stepLevels = levels
    stepLevels[0]["milestoneSteps"] = ["same", "same", "third"]
    duplicateSteps["generatedLevels"] = stepLevels
    invalids.append(("duplicate explicit steps", duplicateSteps))
    var positionWithoutArchitecture = fullSnapshot()
    positionWithoutArchitecture.removeValue(forKey: "goalPathArchitecture")
    invalids.append(("position without architecture", positionWithoutArchitecture))
    for (name, snapshot) in invalids {
      let rejected = try await unavailable(snapshot)
      try check(rejected, "\(name) rejected")
    }

    var fallbackOverlap = fullSnapshot()
    var fallbackPosition = fallbackOverlap["startingPointPosition"] as! [String: Any]
    fallbackPosition["completed"] = ["Foundation"]
    fallbackPosition["uncompleted"] = ["Foundation", "Delivery", "Scale"]
    fallbackOverlap["startingPointPosition"] = fallbackPosition
    let overlapMapped = try mapped(await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try root(fallbackOverlap))).scan())
    try check(overlapMapped.1.stages.first?.status == .current, "current stage wins overlap fallback")
    let rawOverlap = try foundationObject(
      overlapMapped.1.roadmapVersions[0].snapshot["startingPointCurrentPosition"]!)
      as! [String: Any]
    try check(
      (rawOverlap["completed"] as! [String]).contains("Foundation")
        && (rawOverlap["uncompleted"] as! [String]).contains("Foundation"),
      "raw audit preserves fallback overlap")
    let formalPosition = overlapMapped.1.positioningSessions[0]
    try check(formalPosition.currentStageId == "stage-1", "formal current stage retained")
    try check(
      !formalPosition.completedStageIds.contains("stage-1")
        && !formalPosition.upcomingStageIds.contains("stage-1"),
      "formal current stage is removed from completed and upcoming sets")

    var noncurrentOverlap = fullSnapshot()
    var noncurrentPosition = noncurrentOverlap["startingPointPosition"] as! [String: Any]
    noncurrentPosition["completed"] = ["Foundation", "Delivery"]
    noncurrentPosition["uncompleted"] = ["Foundation", "Delivery", "Scale"]
    noncurrentOverlap["startingPointPosition"] = noncurrentPosition
    let noncurrentRejected = try await unavailable(noncurrentOverlap)
    try check(noncurrentRejected, "non-current completed/upcoming overlap is rejected")

    var sparseProfile = fullSnapshot()
    var readiness = sparseProfile["goalReadinessProfile"] as! [String: Any]
    readiness["normalizedGoal"] = ""; readiness["goalDomain"] = ""; readiness["deadline"] = ""
    sparseProfile["goalReadinessProfile"] = readiness
    let sparseMapped = try mapped(await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try root(sparseProfile))).scan())
    try check(!sparseMapped.1.goal.normalizedText.isEmpty, "ready profile does not require extra fields")

    var duplicatePath = fullSnapshot()
    duplicatePath["pathMilestones"] = ["Foundation", "Foundation", "Scale"]
    let duplicatePathResult = await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try? root(duplicatePath))).scan()
    guard case .conflict(.ambiguousMilestoneTitle("Foundation")) = duplicatePathResult else {
      throw TestFailure(description: "duplicate path position must conflict")
    }
    try check(true, "duplicate path position conflicts")
    var missingPath = fullSnapshot(); missingPath["pathMilestones"] = ["Delivery", "Scale"]
    let missingRejected = try await unavailable(missingPath)
    try check(missingRejected, "missing path position unavailable")
  }

  await run("mapped fallback repository is read only") {
    let mapping = await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try? root(fullSnapshot()))).scan()
    let value = try mapped(mapping)
    let repository = PlanningLegacyReadOnlyRepository(mapping: mapping)
    let summaries = try await repository.list()
    try check(summaries.map(\.goalId) == [value.1.id], "list exposes mapped Goal")
    let loaded = try await repository.load(goalId: value.1.id)
    try check(loaded.aggregate == value.1, "load exposes mapped aggregate")
    do {
      _ = try await repository.save(PlanningSaveRequest(
        aggregate: value.1, expectedStoredVersion: value.1.aggregateVersion,
        savedAt: "2026-07-22T00:00:00.000Z"))
      throw TestFailure(description: "save unexpectedly succeeded")
    } catch let error as PlanningLegacyReadOnlyRepositoryError {
      try check(error.code == .readOnly, "save rejected as read only")
    }
    do {
      _ = try await repository.recover(goalId: value.1.id)
      throw TestFailure(description: "recover unexpectedly succeeded")
    } catch let error as PlanningLegacyReadOnlyRepositoryError {
      try check(error.code == .readOnly, "recover rejected as read only")
    }
  }

  await run("absent expedition and corrupt snapshots never expose writable fallback") {
    let absent = await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(try? root(nil, includeOther: true))).scan()
    guard case .absent = absent else { throw TestFailure(description: "expected absent") }
    let badOtherData = try JSONSerialization.data(withJSONObject: [
      "territories": ["任务拆解": "not-a-snapshot"],
    ], options: [.sortedKeys])
    let absentWithBadOther = await PlanningLegacyUserDefaultsSource(
      dataSource: DataSourceDouble(badOtherData)).scan()
    guard case .absent = absentWithBadOther else {
      throw TestFailure(description: "bad other territory must remain out of scope")
    }
    try check(true, "absent ignores corrupt non-expedition data")
    let absentRepository = PlanningLegacyReadOnlyRepository(mapping: absent)
    do {
      _ = try await absentRepository.list()
      throw TestFailure(description: "absent repository unexpectedly listed")
    } catch let error as PlanningLegacyReadOnlyRepositoryError {
      try check(error.code == .unavailable, "absent fallback unavailable")
    }
    let corrupt: PlanningLegacyUserDefaultsMapping = .unavailable(.corruptRoot)
    let corruptRepository = PlanningLegacyReadOnlyRepository(mapping: corrupt)
    do {
      _ = try await corruptRepository.load(goalId: "goal")
      throw TestFailure(description: "corrupt repository unexpectedly loaded")
    } catch let error as PlanningLegacyReadOnlyRepositoryError {
      try check(error.code == .unavailable, "corrupt fallback unavailable")
    }
  }

  return TestSummary(casesPassed: casesPassed, checksPassed: checksPassed, failures: failures)
}

@main
private enum PlanningLegacyUserDefaultsTests {
  static func main() async {
    let result = await runCases()
    let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
    print(String(data: try! encoder.encode(result), encoding: .utf8)!)
    if !result.failures.isEmpty { exit(1) }
  }
}
