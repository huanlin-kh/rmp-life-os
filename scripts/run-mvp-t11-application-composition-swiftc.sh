#!/bin/zsh
set -euo pipefail

repo_root="${0:A:h:h}"
build_dir="$(mktemp -d "${TMPDIR:-/tmp}/mvp-t11-composition.XXXXXX")"
trap 'rm -rf "$build_dir"' EXIT

view_state_harness="$build_dir/MVP-T14-ProductionFlowApplicationViewState.swift"
{
  printf '%s\n' 'import Foundation'
  sed -n '/^struct ProductionFlowApplicationViewState: Equatable {$/,/^}$/p' \
    "$repo_root/mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift"
  printf '%s\n' \
    'extension ApplicationIntentRouter {' \
    '    var productionFlowViewState: ProductionFlowApplicationViewState { .empty }' \
    '}'
} > "$view_state_harness"

/usr/bin/xcrun swiftc \
  "$repo_root/tests/kernel/mvp-t11-application-composition-swift-main.swift" \
  "$repo_root/mylifeos/mylifeos/Application/Planning/Composition/PlanningCompositionDependencies.swift" \
  "$repo_root/mylifeos/mylifeos/Application/Planning/Composition/PlanningCompositionContext.swift" \
  "$repo_root/mylifeos/mylifeos/Application/Planning/Composition/PlanningApplicationAssembly.swift" \
  "$repo_root/mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift" \
  "$repo_root/mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift" \
  "$view_state_harness" \
  -o "$build_dir/mvp-t11-composition"

"$build_dir/mvp-t11-composition"
