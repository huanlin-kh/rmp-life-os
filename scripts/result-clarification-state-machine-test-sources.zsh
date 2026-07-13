#!/bin/zsh
ROOT="${RC_TEST_ROOT:-$(cd "$(dirname "${(%):-%x}")/.." && pwd)}"
export RC_STATE_MACHINE_SOURCES=(
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSessionModels.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationDomainClassifierV2.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalSimilarity.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationGoalSwitchDetectorV2.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationStrongResultLibrary.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationOutputGuardV2.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSessionReducer.swift"
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSessionFacade.swift"
)
