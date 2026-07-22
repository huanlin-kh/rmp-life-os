import Foundation

private struct CodecSummary: Codable {
  let checksPassed: Int
  let failures: [String]
  let mappedKinds: Int
}

@main
@MainActor
enum PlanningSwiftDataCodecTestMain {
  static func check(
    _ name: String, _ condition: @autoclosure () throws -> Bool, passed: inout Int,
    failures: inout [String]
  ) {
    do { if try condition() { passed += 1 } else { failures.append(name) } } catch {
      failures.append("\(name):\(error)")
    }
  }

  static func expectError(
    _ name: String, _ expected: PlanningSwiftDataCodecError, _ operation: () throws -> Void,
    passed: inout Int, failures: inout [String]
  ) {
    do {
      try operation()
      failures.append(name)
    } catch let error as PlanningSwiftDataCodecError where error == expected { passed += 1 } catch {
      failures.append("\(name):\(error)")
    }
  }

  static func aggregate(from url: URL) throws -> PlanningContractAggregate {
    let envelope = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
    var value = envelope["value"] as! [String: Any]
    var goal = value["goal"] as! [String: Any]
    goal["originalText"] = "MVP/\"引号\"\\路径"
    value["goal"] = goal
    let created = "2026-07-22T00:00:00.000Z"
    let updated = "2026-07-22T00:01:00.000Z"
    value["aiGenerations"] = [
      [
        "id": "ai-1", "schemaVersion": "1.0.0", "entityVersion": 1, "createdAt": created,
        "updatedAt": updated, "goalId": value["id"]!, "targetId": "stage-1", "status": "succeeded",
        "note": "非ASCII/\\\"",
      ]
    ]
    value["userCorrections"] = [
      [
        "id": "correction-1", "schemaVersion": "1.0.0", "entityVersion": 1, "createdAt": created,
        "updatedAt": updated, "goalId": value["id"]!, "targetId": "stage-1",
        "resultingVersionId": "roadmap-version-1",
      ]
    ]
    value["events"] = [
      [
        "id": "event-1", "schemaVersion": "1.0.0", "entityVersion": 1, "createdAt": created,
        "updatedAt": updated, "aggregateId": value["id"]!,
        "aggregateVersion": value["aggregateVersion"]!, "commandId": "command-1",
        "entityId": value["id"]!,
      ]
    ]
    value["todayActionLinks"] = [
      [
        "id": "link-1", "schemaVersion": "1.0.0", "entityVersion": 1, "createdAt": created,
        "updatedAt": updated, "stepId": "step-1", "taskItemId": "task-1",
      ]
    ]
    value["processedCommandIds"] = ["command-1"]
    return try JSONDecoder().decode(
      PlanningContractAggregate.self, from: JSONSerialization.data(withJSONObject: value))
  }

  static func mutating(
    _ aggregate: PlanningContractAggregate, collection: String, index: Int, field: String,
    value: Any
  ) throws -> PlanningContractAggregate {
    var object =
      try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate)) as! [String: Any]
    var rows = object[collection] as! [[String: Any]]
    rows[index][field] = value
    object[collection] = rows
    return try JSONDecoder().decode(
      PlanningContractAggregate.self, from: JSONSerialization.data(withJSONObject: object))
  }

  static func optionalVariant(_ aggregate: PlanningContractAggregate) throws
    -> PlanningContractAggregate
  {
    var object =
      try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate)) as! [String: Any]
    var goal = object["goal"] as! [String: Any]
    goal["optionalContext"] = "上下文/\"引用\""
    object["goal"] = goal
    var roadmaps = object["roadmaps"] as! [[String: Any]]
    roadmaps[0]["loop"] = [
      "fromStageId": "stage-2", "toStageId": "stage-1", "condition": "复盘\\重试", "maxIterations": 2,
    ]
    object["roadmaps"] = roadmaps
    return try JSONDecoder().decode(
      PlanningContractAggregate.self, from: JSONSerialization.data(withJSONObject: object))
  }

  static func reversedAggregate(_ aggregate: PlanningContractAggregate) throws
    -> PlanningContractAggregate
  {
    var object =
      try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate)) as! [String: Any]
    for key in [
      "roadmapVersions", "roadmaps", "stages", "quests", "milestones", "steps",
      "positioningSessions", "aiGenerations", "userCorrections", "events", "todayActionLinks",
    ] {
      let rows = object[key] as! [[String: Any]]
      object[key] = Array(rows.reversed())
    }
    guard JSONSerialization.isValidJSONObject(object) else {
      throw NSError(
        domain: "PlanningSwiftDataCodecTests", code: 1,
        userInfo: [NSLocalizedDescriptionKey: "reversed aggregate is not JSON-compatible"])
    }
    let data = try JSONSerialization.data(withJSONObject: object)
    return try JSONDecoder().decode(PlanningContractAggregate.self, from: data)
  }

  static func historicalAggregate(_ aggregate: PlanningContractAggregate, version: Int) throws
    -> PlanningContractAggregate
  {
    var object =
      try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate)) as! [String: Any]
    object["aggregateVersion"] = version
    object["events"] = [[String: Any]]()
    object["processedCommandIds"] = [String]()
    guard JSONSerialization.isValidJSONObject(object) else {
      throw NSError(
        domain: "PlanningSwiftDataCodecTests", code: 2,
        userInfo: [NSLocalizedDescriptionKey: "historical aggregate is not JSON-compatible"])
    }
    return try JSONDecoder().decode(
      PlanningContractAggregate.self, from: JSONSerialization.data(withJSONObject: object))
  }

  static func copyCheckpoint(_ event: PlanningEventRecord, id: String) throws -> PlanningEventRecord
  {
    try PlanningEventRecord(
      id: id,
      metadata: .init(
        schemaVersion: event.schemaVersion,
        entityVersion: event.entityVersion,
        createdAt: event.createdAt,
        updatedAt: event.updatedAt,
        migrationId: event.migrationId
      ),
      aggregateId: event.aggregateId,
      aggregateVersion: event.aggregateVersion,
      commandId: event.commandId,
      entityId: event.entityId,
      payload: event.payload
    )
  }

  static func main() throws {
    var passed = 0
    var failures: [String] = []
    let original = try aggregate(from: URL(fileURLWithPath: CommandLine.arguments[1]))
    let records = try PlanningSwiftDataCodec.encode(original, migrationId: "migration-1")
    let decoded = try PlanningSwiftDataCodec.decode(records)
    check("round-trip-all-fields", decoded == original, passed: &passed, failures: &failures)
    let optionalAggregate = try optionalVariant(original)
    check(
      "nil-and-non-nil-optionals",
      try PlanningSwiftDataCodec.decode(
        PlanningSwiftDataCodec.encode(optionalAggregate, migrationId: nil)) == optionalAggregate,
      passed: &passed, failures: &failures)
    let unsorted = try reversedAggregate(original)
    let unsortedDecoded = try PlanningSwiftDataCodec.decode(
      PlanningSwiftDataCodec.encode(unsorted, migrationId: nil))
    check(
      "unsorted-input-semantic-roundtrip",
      try PlanningSwiftDataCodec.canonicalAggregateData(unsortedDecoded)
        == PlanningSwiftDataCodec.canonicalAggregateData(unsorted), passed: &passed,
      failures: &failures)
    check(
      "thirteen-mappings", records.mappedRecordKindCount == 13, passed: &passed, failures: &failures
    )
    check(
      "checkpoint-append-only",
      records.events.count == original.events.count + 1 && records.checkpointCount == 1,
      passed: &passed, failures: &failures)
    let currentPayloads =
      [records.goal.payload] + records.roadmaps.map(\.payload) + records.stages.map(\.payload)
      + records.quests.map(\.payload) + records.milestones.map(\.payload)
      + records.steps.map(\.payload)
      + records.positioningSessions.map(\.payload) + records.aiGenerations.map(\.payload)
      + records.userCorrections.map(\.payload) + records.todayActionLinks.map(\.payload)
    check(
      "no-whole-aggregate-current-row",
      currentPayloads.allSatisfy { !$0.contains(Data("roadmapVersions".utf8)) }, passed: &passed,
      failures: &failures)
    let fingerprint = try PlanningSwiftDataCodec.fingerprint(records)
    var reversed = records
    reversed.reversePhysicalOrder()
    check(
      "physical-order-independent",
      try PlanningSwiftDataCodec.decode(reversed) == original
        && PlanningSwiftDataCodec.fingerprint(reversed) == fingerprint, passed: &passed,
      failures: &failures)
    let questMutation = try PlanningSwiftDataCodec.encode(original, migrationId: "migration-1")
    questMutation.quests[0].status = "blocked"
    check(
      "indexed-columns-affect-fingerprint",
      try PlanningSwiftDataCodec.fingerprint(questMutation) != fingerprint, passed: &passed,
      failures: &failures)
    var duplicate = records
    duplicate.stages.append(duplicate.stages[0])
    expectError(
      "duplicate-id", .duplicateID, { _ = try PlanningSwiftDataCodec.decode(duplicate) },
      passed: &passed, failures: &failures)
    let dangling = try mutating(
      original, collection: "stages", index: 0, field: "roadmapId", value: "missing-roadmap")
    expectError(
      "dangling-reference", .danglingReference,
      { _ = try PlanningSwiftDataCodec.encode(dangling, migrationId: nil) }, passed: &passed,
      failures: &failures)
    let reservedCheckpointCommand = try mutating(
      original, collection: "events", index: 0, field: "commandId",
      value: "__planning_checkpoint__")
    let reservedCheckpointRecords = try PlanningSwiftDataCodec.encode(
      reservedCheckpointCommand, migrationId: nil)
    check(
      "reserved-command-domain-event-roundtrip",
      try PlanningSwiftDataCodec.decode(reservedCheckpointRecords) == reservedCheckpointCommand
        && reservedCheckpointRecords.checkpointCount == 1,
      passed: &passed, failures: &failures)
    let generatedCheckpointID = "checkpoint:\(original.id):\(original.aggregateVersion)"
    let collidingCheckpointID = try mutating(
      original, collection: "events", index: 0, field: "id", value: generatedCheckpointID)
    let collidingCheckpointRecords = try PlanningSwiftDataCodec.encode(
      collidingCheckpointID, migrationId: nil)
    let generatedCheckpoint = collidingCheckpointRecords.events.first {
      PlanningSwiftDataCodec.isCheckpoint($0)
    }
    let decodedCheckpointCollision = try PlanningSwiftDataCodec.decode(collidingCheckpointRecords)
    check(
      "generated-checkpoint-id-collision-roundtrip",
      generatedCheckpoint?.id != generatedCheckpointID
        && decodedCheckpointCollision == collidingCheckpointID,
      passed: &passed, failures: &failures)
    let invalidOrder = try mutating(
      original, collection: "stages", index: 0, field: "order", value: 99)
    expectError(
      "invalid-order", .invalidOrder,
      { _ = try PlanningSwiftDataCodec.encode(invalidOrder, migrationId: nil) }, passed: &passed,
      failures: &failures)
    let mismatch = try PlanningSwiftDataCodec.encode(original, migrationId: "migration-1")
    mismatch.events[mismatch.events.count - 1].payload.append(0)
    expectError(
      "corrupted-checkpoint-unavailable", .missingCheckpoint,
      { _ = try PlanningSwiftDataCodec.decode(mismatch) }, passed: &passed, failures: &failures)
    let foreignCheckpointAggregate = try PlanningSwiftDataCodec.encode(
      original, migrationId: "migration-1")
    foreignCheckpointAggregate.events.first { PlanningSwiftDataCodec.isCheckpoint($0) }?
      .aggregateId = "foreign-aggregate"
    expectError(
      "checkpoint-aggregate-binding", .checkpointMismatch,
      { _ = try PlanningSwiftDataCodec.decode(foreignCheckpointAggregate) }, passed: &passed,
      failures: &failures)
    let foreignCheckpointEntity = try PlanningSwiftDataCodec.encode(
      original, migrationId: "migration-1")
    foreignCheckpointEntity.events.first { PlanningSwiftDataCodec.isCheckpoint($0) }?.entityId =
      "foreign-entity"
    expectError(
      "checkpoint-entity-binding", .checkpointMismatch,
      { _ = try PlanningSwiftDataCodec.decode(foreignCheckpointEntity) }, passed: &passed,
      failures: &failures)
    var missing = records
    missing.events.removeAll { PlanningSwiftDataCodec.isCheckpoint($0) }
    expectError(
      "missing-checkpoint", .missingCheckpoint, { _ = try PlanningSwiftDataCodec.decode(missing) },
      passed: &passed, failures: &failures)
    let tampered = try PlanningSwiftDataCodec.encode(original, migrationId: "migration-1")
    var tamperedStep =
      try JSONSerialization.jsonObject(with: tampered.steps[0].payload) as! [String: Any]
    tamperedStep["milestoneId"] = "other"
    tampered.steps[0].payload = try JSONSerialization.data(
      withJSONObject: tamperedStep, options: [.sortedKeys, .withoutEscapingSlashes])
    expectError(
      "payload-index-mismatch", .indexedPayloadMismatch,
      { _ = try PlanningSwiftDataCodec.decode(tampered) }, passed: &passed, failures: &failures)
    let alternate = try mutating(
      original, collection: "stages", index: 0, field: "title", value: "checkpoint-only-title")
    let checkpointOnly = try PlanningSwiftDataCodec.encode(original, migrationId: "migration-1")
    let checkpointIndex = checkpointOnly.events.firstIndex {
      PlanningSwiftDataCodec.isCheckpoint($0)
    }!
    var envelope = try JSONDecoder().decode(
      PlanningSwiftDataCheckpointEnvelope.self, from: checkpointOnly.events[checkpointIndex].payload
    )
    envelope = .init(
      marker: envelope.marker, nonAuthoritative: true, aggregateVersion: envelope.aggregateVersion,
      recordFingerprint: envelope.recordFingerprint,
      aggregateCheckpoint: try JSONEncoder().encode(alternate))
    checkpointOnly.events[checkpointIndex].payload = try JSONEncoder().encode(envelope)
    expectError(
      "checkpoint-not-decode-authority", .checkpointMismatch,
      { _ = try PlanningSwiftDataCodec.decode(checkpointOnly) }, passed: &passed,
      failures: &failures)
    var historical = records
    let oldRecords = try PlanningSwiftDataCodec.encode(
      try historicalAggregate(original, version: original.aggregateVersion - 1),
      migrationId: "migration-1")
    let olderRecords = try PlanningSwiftDataCodec.encode(
      try historicalAggregate(original, version: original.aggregateVersion - 2),
      migrationId: "migration-1")
    let oldCheckpoint = oldRecords.events.first { PlanningSwiftDataCodec.isCheckpoint($0) }!
    let olderCheckpoint = olderRecords.events.first { PlanningSwiftDataCodec.isCheckpoint($0) }!
    historical.events.append(oldCheckpoint)
    historical.events.append(olderCheckpoint)
    check(
      "old-checkpoint-retained",
      try PlanningSwiftDataCodec.decode(historical) == original
        && PlanningSwiftDataCodec.fingerprint(historical) == fingerprint
        && historical.checkpointCount == 3,
      passed: &passed, failures: &failures)
    var duplicateCheckpoint = records
    let duplicateCurrent = try copyCheckpoint(
      records.events.last!, id: records.events.last!.id + ":duplicate")
    duplicateCheckpoint.events.append(duplicateCurrent)
    expectError(
      "duplicate-current-checkpoint", .checkpointMismatch,
      { _ = try PlanningSwiftDataCodec.decode(duplicateCheckpoint) }, passed: &passed,
      failures: &failures)
    var rootMismatch = records
    rootMismatch.root = .init(
      id: records.root.id, schemaVersion: records.root.schemaVersion,
      aggregateVersion: records.root.aggregateVersion, processedCommandIds: ["other-command"])
    expectError(
      "goal-root-envelope-authority", .indexedPayloadMismatch,
      { _ = try PlanningSwiftDataCodec.decode(rootMismatch) }, passed: &passed, failures: &failures)
    let metadataMismatch = try PlanningSwiftDataCodec.encode(original, migrationId: nil)
    metadataMismatch.stages[0].schemaVersion = "other"
    expectError(
      "row-payload-metadata-mismatch", .indexedPayloadMismatch,
      { _ = try PlanningSwiftDataCodec.decode(metadataMismatch) }, passed: &passed,
      failures: &failures)
    let goalVersionMismatch = try PlanningSwiftDataCodec.encode(original, migrationId: nil)
    goalVersionMismatch.goal.aggregateVersion += 1
    expectError(
      "goal-aggregate-version-mismatch", .indexedPayloadMismatch,
      { _ = try PlanningSwiftDataCodec.decode(goalVersionMismatch) }, passed: &passed,
      failures: &failures)
    check(
      "stable-sha256",
      fingerprint.count == 64 && fingerprint.allSatisfy { $0.isHexDigit && !$0.isUppercase },
      passed: &passed, failures: &failures)
    let summary = CodecSummary(
      checksPassed: passed, failures: failures.sorted(), mappedKinds: records.mappedRecordKindCount)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    print(String(decoding: try encoder.encode(summary), as: UTF8.self))
  }
}
