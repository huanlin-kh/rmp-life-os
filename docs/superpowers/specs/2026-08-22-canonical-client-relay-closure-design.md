# Canonical Client↔Relay Closure Design

## Boundary

SwiftUI remains the product delivery surface and `PlanningCoordinator` remains the unique planning orchestrator. Client AI traffic is adapted into a strict Relay request. The Client does not select a Provider endpoint, read a Provider key, or treat free text as product state.

## Contract

Each request carries an authenticated session boundary, an RFC 4122 correlation UUID, a request identifier, a deterministic fingerprint, a typed operation, and a bounded JSON payload. The response is decoded as a typed safe result. Unknown codes, malformed payloads, identity mismatches, or correlation mismatches fail closed.

## Runtime

`RelayURLProtocol` intercepts the legacy URLSession-shaped AI call boundary and routes it through `RelayRequestAdapter`. This preserves existing UI/application call sites while eliminating direct Client-to-Provider routing. `RelaySessionAuthority` owns only the non-secret Relay session inputs required by the authenticated boundary.

## Safety

Provider secrets never enter the Client. Replay, quota, budget, revocation, kill switch, timeout, cancellation, and invalid-output semantics remain Relay authorities. Domain state changes only through existing typed Command/Event transitions.
