#!/usr/bin/env bash
set -euo pipefail

task_tmp_dir="$(mktemp -d)"
trap 'rm -rf "$task_tmp_dir"' EXIT

swiftc -parse-as-library -o "$task_tmp_dir/mvp-t14-production-flow" \
  mylifeos/mylifeos/Models/ProblemArchiveWorkspace.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationIntentContract.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationViewStateContract.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationSafeErrorMapper.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationIntentHandler.swift \
  mylifeos/mylifeos/Application/Intent/ApplicationIntentSession.swift \
  tests/kernel/mvp-t14-production-flow-swift-main.swift

"$task_tmp_dir/mvp-t14-production-flow"
