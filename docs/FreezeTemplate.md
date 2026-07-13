# Freeze Template

Every RMP milestone from M5 onward uses the same freeze template. Only the milestone number, module name, frozen module names, regression command, and next allowed module may change.

## Standard Order

```text
Library
↓
Contract
↓
Engine
↓
Unit Test
↓
Integration Test
↓
Architecture Review
↓
Freeze
```

## Required Freeze Artifacts

- `docs/Milestones/M{N}.md`
- `docs/FreezePolicy.md`
- `docs/RMP-Roadmap.md`
- `docs/CHANGELOG.md`
- `docs/Legacy.md` when legacy engines exist
- `package.json` regression command: `npm run test:m{N}`
- CI merge gate for modified frozen modules
- Freeze acceptance test

## Exception Rule

Frozen modules may be modified only when at least one condition is true:

- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying frozen modules is forbidden.

## Merge Rule

Any pull request that modifies a frozen module must run that milestone regression command. All tests must pass before merge.
