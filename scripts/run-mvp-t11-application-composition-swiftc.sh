#!/bin/zsh
set -euo pipefail

repo_root="${0:A:h:h}"
build_dir="$(mktemp -d "${TMPDIR:-/tmp}/mvp-t11-composition.XXXXXX")"
trap 'rm -rf "$build_dir"' EXIT

/usr/bin/xcrun swiftc \
  "$repo_root/tests/kernel/mvp-t11-application-composition-swift-main.swift" \
  "$repo_root/mylifeos/mylifeos/Application/Planning/Composition/PlanningCompositionDependencies.swift" \
  "$repo_root/mylifeos/mylifeos/Application/Planning/Composition/PlanningCompositionContext.swift" \
  "$repo_root/mylifeos/mylifeos/Application/Planning/Composition/PlanningApplicationAssembly.swift" \
  "$repo_root/mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift" \
  "$repo_root/mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift" \
  -o "$build_dir/mvp-t11-composition"

"$build_dir/mvp-t11-composition"
