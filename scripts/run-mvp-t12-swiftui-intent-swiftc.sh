#!/usr/bin/env bash
set -euo pipefail

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

swiftc -parse-as-library -o "$tmp_dir/mvp-t12-intent" \
  mylifeos/mylifeos/Models/ProblemArchiveWorkspace.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationIntentContract.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationViewStateContract.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationSafeErrorMapper.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationIntentHandler.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationIntentSession.swift \
  tests/kernel/mvp-t12-swiftui-intent-swift-main.swift

"$tmp_dir/mvp-t12-intent"
