import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";

const statsPath = "mylifeos/mylifeos/Models/FocusRoundStatsRules.swift";
const dayViewPath = "mylifeos/mylifeos/Models/FocusRoundDayViewRules.swift";
const crystalPath = "mylifeos/mylifeos/DeepFocus/Models/FocusCrystalRewardRules.swift";
const layoutPath = "mylifeos/mylifeos/Views/ActionPageLayout.swift";
const replicaPath = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift";

const statsSource = readFileSync(statsPath, "utf8");
const dayViewSource = readFileSync(dayViewPath, "utf8");
const crystalSource = existsSync(crystalPath) ? readFileSync(crystalPath, "utf8") : "";
const layoutSource = readFileSync(layoutPath, "utf8");
const replicaBytes = readFileSync(replicaPath);

function gitBlobSha(bytes) {
  const header = Buffer.from(`blob ${bytes.length}\0`);
  return createHash("sha1").update(header).update(bytes).digest("hex");
}

function swiftFunctionBody(source, signature) {
  const start = source.indexOf(signature);
  assert.ok(start >= 0, `missing Swift function: ${signature}`);
  const open = source.indexOf("{", start);
  let depth = 0;
  for (let index = open; index < source.length; index += 1) {
    if (source[index] === "{") depth += 1;
    if (source[index] === "}") {
      depth -= 1;
      if (depth === 0) return source.slice(open, index + 1);
    }
  }
  throw new Error(`Could not extract Swift function body for ${signature}`);
}

for (const signature of [
  "static func consecutiveSuccessfulCountForDisplay(",
  "static func highestConsecutiveSuccessfulCountForDisplay(",
  "static func rankedConsecutiveStreaksForDisplay(",
  "static func roundHistoryForDisplay(",
  "static func daysWithRoundsForDisplay(",
]) {
  const body = swiftFunctionBody(statsSource, signature);
  assert.doesNotMatch(body, /UserDefaults\.standard\.(set|removeObject)/);
}
assert.ok(statsSource.includes("private static func settledOutcomesForDisplay("));

assert.ok(crystalSource.includes("enum FocusCrystalRewardRules"));
assert.ok(crystalSource.includes("static func normalSuccessReward(minutes: Int) -> Int"));
assert.ok(crystalSource.includes("static let minutesPerCrystalUnit = 15"));
assert.ok(crystalSource.includes("let resolved = max(0, minutes)"));
assert.ok(crystalSource.includes("return resolved / minutesPerCrystalUnit"));

const rewardHelper = swiftFunctionBody(
  layoutSource,
  "private func focusStepCrystalReward(forMinutes minutes: Int) -> Int",
);
assert.ok(rewardHelper.includes("FocusCrystalRewardRules.normalSuccessReward(minutes: minutes)"));
assert.ok(!rewardHelper.includes("max(0, minutes) / 15"));

const minutesBody = swiftFunctionBody(
  dayViewSource,
  "static func completedFocusMinutesByDayKey(",
);
const sourcesBody = swiftFunctionBody(dayViewSource, "static func completedFocusSources<T>(");
assert.ok(minutesBody.includes("$0.settled && $0.succeeded"));
assert.ok(sourcesBody.includes("settled($0) && succeeded($0)"));

assert.equal(gitBlobSha(replicaBytes), "6c9d38c08b1032e60f695fb7e673954ce7ae5426");

process.stdout.write("P1 additional definition exception boundary: 4/4 PASS\n");
