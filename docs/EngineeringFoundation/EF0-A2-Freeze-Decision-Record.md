# EF0-A2 Freeze Decision Record

Baseline Commit SHA: `fcfa5f47e2c02264bddc8615101f917a38f9e6d9`

Artifact: EF0-A2 Application Contract Foundation  
Status: FROZEN  
Authority: Human Approved  
Scope: Contract only  
Version: 1.0.0  
Decision Date: 2026-08-09

Not Included:

- Session
- Handler
- Coordinator
- Repository
- SwiftData
- AI Gateway
- UI Migration
- Phase 1
- Personal Model
- Memory

## Decision

The validated EF0-A2 candidate is accepted as the frozen Phase 0 Application Contract Foundation. TypeScript remains the semantic authority, JSON Schema the structural validation authority, Swift the client mirror, and the shared fixture the parity evidence.

This decision freezes the contract surface only. It does not declare Runtime completion, does not open M7, and does not grant implementation authority to EF0-A3 or any excluded subsystem.

## Change Control

Any future change to the frozen paths requires an explicit governance exception, compatibility analysis, version decision, updated evidence and decision records, Human Approval, and passing EF0-A2 contract and freeze regression tests.

The only permitted next governance action is a separately submitted `EF0-A3 Authorization Request`. No successor is automatic.
