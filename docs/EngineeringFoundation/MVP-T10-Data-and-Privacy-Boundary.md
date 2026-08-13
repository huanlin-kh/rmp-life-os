# MVP-T10 Data and Privacy Boundary

## Data authority

Closed Beta is local-first. SwiftData is accessed through the governed
Repository; historical versions are append-preserving and recoverable. Remote
sync, cloud backend selection, cross-user data and secondary persistence are not
authorized.

## AI boundary

SwiftUI emits Intent through the Application boundary. AI may return Candidate
or Proposal only. Outputs must pass Contract/Schema, business-rule and request-
fingerprint validation. Human Decision is required before protected Version
Commit; failure and cancellation are explicit.

## Collection and minimization

Store only data required for the user-approved planning flow: controlled IDs,
versions, timestamps, bounded state, result status, reason codes and necessary
recovery/audit references. Governance Audit must not retain full user questions,
chat transcripts, Personal Model, Prompt, AI response, tokens, API keys,
passwords, database secrets or unnecessary device identifiers.

## Deletion, recovery and access

Deletion removes the targeted user content while retaining only the minimum
non-sensitive deletion proof. Recovery never silently overwrites accepted
history. Critical audit or persistence failure is fail-closed. There is no
Analytics, Memory or identity inference authority in this scope.

## Security and authority ceiling

Secrets must remain outside stored events and version payloads. Test/preview
Next.js assets cannot become a product entry. Any cloud transfer, new sensitive
category, new actor, new writer or authority change requires an approved Task
Card, privacy/security review and applicable Frozen Exception.
