#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-persistence-repository-build.XXXXXX")"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/planning-persistence-repository-fs.XXXXXX")"
trap 'rm -rf "$BUILD_DIR" "$TEST_ROOT"' EXIT

python3 - "$ROOT" "$BUILD_DIR" "$TEST_ROOT" <<'PY'
import glob
import os
import signal
import subprocess
import sys
import time

root, build_dir, test_root = sys.argv[1:]
timeout_seconds = float(os.environ.get("PLANNING_PERSISTENCE_REPOSITORY_TIMEOUT_SECONDS", "45"))
hang_stage = os.environ.get("PLANNING_PERSISTENCE_REPOSITORY_HANG_STAGE")
hang_mode = os.environ.get("PLANNING_PERSISTENCE_REPOSITORY_HANG_MODE", "term-responsive")
timeout_audit_file = os.environ.get("PLANNING_PERSISTENCE_REPOSITORY_TIMEOUT_AUDIT_FILE")
hang_pid_file = os.environ.get("PLANNING_PERSISTENCE_REPOSITORY_HANG_PID_FILE")
hang_identity = os.environ.get("PLANNING_PERSISTENCE_REPOSITORY_HANG_IDENTITY")
deadline = time.monotonic() + timeout_seconds
binary = os.path.join(build_dir, "planning-persistence-repository-tests")


def audit_timeout_signal(name: str) -> None:
    if timeout_audit_file is None:
        return
    with open(timeout_audit_file, "a", encoding="utf-8") as audit:
        audit.write(f"{name} {time.monotonic():.9f}\n")
        audit.flush()


def stop_process_group(process: subprocess.Popen[str]) -> None:
    try:
        os.killpg(process.pid, signal.SIGTERM)
        audit_timeout_signal("TERM")
    except ProcessLookupError:
        return
    try:
        process.communicate(timeout=1.0)
        return
    except subprocess.TimeoutExpired:
        pass
    try:
        os.killpg(process.pid, signal.SIGKILL)
        audit_timeout_signal("KILL")
    except ProcessLookupError:
        pass
    process.communicate()


def run_stage(name: str, command: list[str]) -> str:
    if hang_stage == name:
        if hang_mode == "term-resistant":
            command = [
                sys.executable,
                "-c",
                "import signal,time; signal.signal(signal.SIGTERM, signal.SIG_IGN); time.sleep(3600)",
            ]
            if hang_identity is not None:
                command.append(hang_identity)
        else:
            command = ["/bin/sh", "-c", "sleep 3600 & wait"]
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        print(f"planning persistence repository timed out before {name} ({timeout_seconds:g}s total)", file=sys.stderr)
        raise SystemExit(124)
    process = subprocess.Popen(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        start_new_session=True,
    )
    if hang_stage == name and hang_pid_file is not None:
        with open(hang_pid_file, "w", encoding="utf-8") as pid_file:
            pid_file.write(str(process.pid))
    try:
        stdout, stderr = process.communicate(timeout=remaining)
    except subprocess.TimeoutExpired:
        stop_process_group(process)
        print(f"planning persistence repository timed out during {name} ({timeout_seconds:g}s total)", file=sys.stderr)
        raise SystemExit(124)
    if stderr:
        sys.stderr.write(stderr)
    if process.returncode != 0:
        if stdout:
            sys.stderr.write(stdout)
        print(f"planning persistence repository {name} failed with exit {process.returncode}", file=sys.stderr)
        raise SystemExit(process.returncode)
    return stdout


compile_command = [
    "swiftc",
    "-swift-version", "6",
    "-strict-concurrency=complete",
    "-warnings-as-errors",
    os.path.join(root, "mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift"),
    *sorted(glob.glob(os.path.join(root, "mylifeos/mylifeos/Models/PlanningPersistence/*.swift"))),
    os.path.join(root, "scripts/test-planning-persistence-repository.swift"),
    "-o", binary,
]
compile_stdout = run_stage("compile", compile_command)
if compile_stdout:
    sys.stderr.write(compile_stdout)

output = run_stage("runner", [binary, test_root]).strip()
expected = '{"failures":[],"failurePointsPassed":10,"passed":17}'
if output != expected:
    print(f"planning persistence repository runner returned unexpected stdout: {output}", file=sys.stderr)
    raise SystemExit(1)
print(output)
PY
