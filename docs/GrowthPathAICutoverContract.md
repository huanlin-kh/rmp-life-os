# Growth Path AI Cutover Contract

Version: 1.0.0

Status: PASS

Milestone: CBP4-CUTOVER-EX1

The Contract permits exactly one internal atomic envelope: validated
`goal_analysis` candidate plus complete internal generation audit, correlated to
the current goal, aggregate version, generation ID, and request fingerprint.
It grants no public API, Command, persistence, or second entry. The Coordinator
orchestrates; the Reducer owns the canonical atomic transition; the Repository
remains the persistence boundary. Raw provider diagnostics are internal only.
