# MVP-T06 Isolation and Cutover Plan

## Sequence

1. Add RED source guards for active View AI, Repository/SwiftData, business
   UserDefaults, raw Store mutation, migration writes and production mocks.
2. Add `LegacyRuntimeBoundary` with exact key policy, read-only legacy snapshot,
   explicit commands and typed rejection. It may not import SwiftUI, AI,
   Repository, SwiftData or PlanningCoordinator.
3. Convert the admitted View/ViewModel call sites to intents and read DTOs.
4. Make the three admitted Store write APIs boundary-internal while retaining
   byte-compatible reads and migration data.
5. Prove `LegacyStarterGuidePage` remains unconstructable and its direct AI body
   cannot become an active View path.
6. Prove `.expedition` Store rejection and all Gate 1/Gate 2 invariants remain.

## Key policy

Allowed preference families are onboarding visibility, navigation/chrome,
appearance, preview/debug and non-business layout. Denied direct-View families
include tasks, goal/planning aggregate, accepted AI output, reward/economy,
focus completion and Domain version. Existing denied-key bytes are preserved;
only their writer ownership moves.

## Fail-closed behavior

Unknown keys, unknown commands, a View importing the boundary's storage
implementation, a second writer, or an attempt to write migration source bytes
returns an explicit rejection and produces no mutation. There is no silent
double-write and no fallback to a legacy mutator.
