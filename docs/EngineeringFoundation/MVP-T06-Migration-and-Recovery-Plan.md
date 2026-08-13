# MVP-T06 Migration and Recovery Plan

MVP-T06 changes writer ownership, not storage format. Existing UserDefaults,
file, SwiftData, migration-ledger and Store bytes are never deleted or moved.

1. Capture parent blob and SHA-256 for every Runtime path and a key-presence/
   value-hash snapshot for admitted business keys.
2. First boundary read accepts the existing encoding and validates it before
   returning a DTO. Invalid input yields an explicit unavailable/corrupt state.
3. A command writes once through the boundary using the existing key encoding;
   there is no shadow key or dual write.
4. Planning migration sources remain read-only, idempotent and ledger-bound.
   Failure never records completion; a newer canonical version is never
   overwritten.
5. Recovery compares pre/post hashes, restores only an independently saved
   valid value, and never re-enables a View or Store writer.
6. Code rollback is a separately authorized revert of the single Candidate.
   Data rollback is normally unnecessary because formats and keys do not
   change; no reset, clean, stash or broad workspace operation is permitted.
