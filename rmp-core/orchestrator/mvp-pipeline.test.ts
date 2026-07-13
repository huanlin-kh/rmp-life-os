import { describe, expect, it } from "vitest";
import {
  runRMPMVP,
  runRMPMVPActionEngine,
  runRMPMVPIntentEngine,
  runRMPMVPResultEngine,
  runRMPMVPVerificationEngine,
} from "./mvp-pipeline";

describe("RMP MVP pipeline", () => {
  it("runs only Intent -> Result -> Verify -> Action for a money input", () => {
    const result = runRMPMVP("我想赚钱", "session-001");

    expect(result.turns).toEqual(["intent", "result", "verify", "action"]);
    expect(result.state).toMatchObject({
      sessionId: "session-001",
      rawInput: "我想赚钱",
      domain: "财富",
      result: "获得副业收入",
      verificationGoal: "30天获得 >= 1000元副业收入",
      currentAction: "发送3条私信",
      status: "action",
      currentStage: 0,
    });
    expect(result.state.evidence).toEqual([
      "intent:财富",
      "result:获得副业收入",
      "verify:30天获得 >= 1000元副业收入",
      "action:发送3条私信",
    ]);
    expect(result.state.stages).toEqual([]);
    expect(result.action).toEqual({
      task: "发送3条私信",
      target: "获得1个回应",
      completionStandard: "至少1人回复",
      estimatedMinutes: 15,
    });
  });

  it("keeps modules scoped to their own layer", () => {
    const intent = runRMPMVPIntentEngine({ rawInput: "我想变美" });
    expect(intent).toEqual({ domain: "形象" });

    const result = runRMPMVPResultEngine({ domain: intent.domain });
    expect(result).toEqual({
      result: "改善皮肤状态",
      candidates: ["改善皮肤状态", "提升体脂/减脂成功", "提升整体形象评分"],
    });

    const verification = runRMPMVPVerificationEngine({ result: result.result });
    expect(verification).toEqual({
      verificationGoal: "30天皮肤状态明显改善并可对比记录",
    });

    const action = runRMPMVPActionEngine({ result: result.result });
    expect(action).toEqual({
      task: "完成1组皮肤前后对比记录",
      target: "获得1份可对比记录",
      completionStandard: "照片/记录可复查",
      estimatedMinutes: 15,
    });
  });
});
