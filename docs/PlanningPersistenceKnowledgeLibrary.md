# Planning Persistence Knowledge Library

Status: READY

Milestone: CBP2 — Planning Local Persistence

MDS position: Step 1 — Knowledge Library

## 1. Scope

This library is the authoritative TypeScript policy source for CBP2 local persistence. It contains only data, pure formatting and encoding functions, validation, and tests. It does not implement a Repository, filesystem access, persistence Engine, UI, AI/LLM integration, or network behavior.

The exported authoritative rules and every nested object or array are deeply frozen at runtime. Callers may clone rules for validation tests, but cannot mutate the shared policy graph.

CBP1 domain types, schemas, state transitions, commands, Events, and semantics are frozen inputs. This module may persist them later in CBP2, but it may not change their meaning.

## 2. Storage Root and Layout

The storage format version is `1`. The production root components are fixed as `Planning/v1` below Application Support.

```text
Planning/v1/
├── index.json
├── index.backup.json
└── goals/
    └── <canonical-percent-encoded-goal-id>/
        ├── HEAD.json
        ├── HEAD.backup.json
        ├── commits/
        │   └── v########/
        │       ├── aggregate.json
        │       ├── events.jsonl
        │       └── metadata.json
        ├── staging/
        └── quarantine/
```

Commit directory versions are integers from `1` through `99,999,999`, formatted as `v` plus exactly eight zero-padded decimal digits. Values outside that range and non-integers fail with `COMMIT_VERSION_OUT_OF_RANGE`.

## 3. Safe Goal Path Components

Goal IDs must be non-empty and are encoded from their UTF-8 bytes. Only ASCII letters, ASCII digits, `-`, `_`, and `~` remain literal. Every other byte is `%HH` with uppercase hexadecimal digits. In particular, `.` and `/` are unsafe and must be encoded. This prevents an empty component, `.`/`..`, separator, Unicode, and alternate-spelling path ambiguity.

Decoding accepts only the canonical representation: percent sequences must be complete uppercase `%HH`, bytes must be valid UTF-8, safe bytes must not be percent-escaped, unsafe bytes must not appear literally, and re-encoding the decoded value must reproduce the input exactly. Malformed, invalid UTF-8, or non-canonical input fails with `INVALID_GOAL_PATH_COMPONENT`.

The encoded filename component is ASCII and may be at most 255 UTF-8 bytes, matching the APFS filename-component boundary. The limit is applied after percent expansion: 255 safe ASCII characters fit, while 256 do not; 28 `中` characters encode to 252 bytes, while 29 encode to 261 bytes and are rejected with `GOAL_PATH_COMPONENT_TOO_LONG`.

## 4. Integrity, Protection, and Size Bounds

- Integrity algorithm: SHA-256 over the exact persisted bytes.
- iOS file protection: `.complete` for the root and every descendant artifact. A weaker policy is invalid.
- Maximum encoded Aggregate: 16 MiB (`16,777,216` bytes).
- Maximum encoded individual Event: 256 KiB (`262,144` bytes).

SHA-256 provides integrity, not application-layer encryption.

## 5. Version and Event Rules

For every save, `target version = stored version + 1`. New Event Aggregate versions are contiguous and end at the target Aggregate version. Version gaps, stale targets, missing terminal Events, and unsupported schema versions are invalid.

## 6. Recovery and No-Data-Loss Rules

Recovery validates candidates in this exact order:

1. `primary_head`
2. `backup_head`
3. `descending_commits`

Corrupt artifacts are moved to quarantine and are never deleted by CBP2. The global index is rebuildable and never authoritative. Missing, stale, or corrupt index data may be rebuilt from valid Goal metadata. Unrecoverable Goal data returns `STORE_CORRUPTED`; the store must never silently reset or create an empty replacement Goal.

## 7. Stable Errors

The ten public error codes, in canonical order, are:

1. `GOAL_NOT_FOUND`
2. `VERSION_CONFLICT`
3. `AGGREGATE_INVALID`
4. `EVENT_SEQUENCE_INVALID`
5. `UNSUPPORTED_SCHEMA_VERSION`
6. `ENCODING_FAILED`
7. `INTEGRITY_MISMATCH`
8. `FILE_PROTECTION_FAILED`
9. `IO_OPERATION_FAILED`
10. `STORE_CORRUPTED`

## 8. Stable Warnings

The five public warning codes, in canonical order, are:

1. `RECOVERED_FROM_BACKUP_HEAD`
2. `RECOVERED_FROM_HISTORICAL_COMMIT`
3. `CORRUPT_ARTIFACT_QUARANTINED`
4. `INDEX_REBUILT`
5. `INDEX_UPDATE_DEFERRED`

## 9. Internal Helper Errors

`COMMIT_VERSION_OUT_OF_RANGE`, `INVALID_GOAL_PATH_COMPONENT`, and `GOAL_PATH_COMPONENT_TOO_LONG` are internal Knowledge Library/helper errors. They are not additions to the ten stable public persistence errors. A future Repository boundary must map an overlong Goal path component to public `ENCODING_FAILED`; this Step 1 module does not implement that mapping.

## 10. Explicit Prohibitions

MDS Step 1 forbids implementation of Repository behavior, `FileManager` access, or an Engine. This library also forbids UI dependencies, AI/LLM calls, network access, `UserDefaults`, SwiftData, and CBP1 semantic changes. It performs no I/O and exposes no state-writing behavior.

## 11. Validation

`validatePlanningPersistenceKnowledgeLibrary` rejects drift in the root, fixed layout, commit bounds, canonical Goal encoding policy, SHA-256 policy, `.complete` protection, byte limits, version continuity, recovery behavior, stable errors and warnings, or explicit prohibitions. Every error names the affected rule path so drift is locatable.
