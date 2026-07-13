import { describe, expect, it } from "vitest";
import { IntentEngine, type IntentInput, type IntentOutput } from "../modules/intent-engine";
import { createConversationState } from "../../lib/rmp-conversation-state/conversation-state";

const cases: Array<[string, IntentOutput["domain"]]> = [
  ["我想赚钱", "wealth_income"],
  ["我想搞钱", "wealth_income"],
  ["我想财富自由", "wealth_income"],
  ["我想找工作", "career_job"],
  ["我想拿Offer", "career_job"],
  ["我想创业", "startup_business"],
  ["我想做自媒体", "startup_business"],
  ["我想减肥", "health_weight"],
  ["我想健身", "health_weight"],
  ["我想变美", "appearance"],
  ["我想改善皮肤", "appearance"],
  ["我想脱单", "relationship"],
  ["我想谈恋爱", "relationship"],
  ["我想自律", "execution"],
  ["我总是拖延", "execution"],
  ["我想改变命运", "life_direction"],
  ["我想成功", "life_direction"],
  ["我想考过教师资格证", "exam_certificate"],
  ["我想考过电工证", "exam_certificate"],
  ["我想过英语六级", "exam_certificate"],
  ["我想家庭和睦", "family_harmony"],
  ["我想改善和父母关系", "family_harmony"],
  ["我很焦虑", "emotion_state"],
  ["我很崩溃", "emotion_state"],
];

function classify(userInput: string, state = createConversationState()): IntentOutput {
  return IntentEngine({ state, userInput });
}

describe("RMP Intent Engine V1", () => {
  it.each(cases)("classifies %s as %s", (userInput, domain) => {
    expect(classify(userInput).domain).toBe(domain);
  });

  it("returns only the V1 intent output fields", () => {
    const output = classify("我想考过电工证");

    expect(Object.keys(output).sort()).toEqual(["confidence", "domain", "normalizedKeywords", "reason"]);
    expect(output).toMatchObject({
      domain: "exam_certificate",
      confidence: 0.95,
      normalizedKeywords: expect.arrayContaining(["电工证"]),
    });
  });

  it("adds stable normalized domain keywords to concrete matches", () => {
    expect(classify("我想考过电工证").normalizedKeywords).toEqual(expect.arrayContaining(["电工证", "证书"]));
    expect(classify("我想变美").normalizedKeywords).toEqual(expect.arrayContaining(["变美", "形象"]));
    expect(classify("我想赚钱但是不知道做什么").normalizedKeywords).toEqual(expect.arrayContaining(["赚钱", "收入"]));
    expect(classify("我很崩溃不知道怎么办").normalizedKeywords).toEqual(expect.arrayContaining(["崩溃", "情绪"]));
  });

  it("applies the required priority rules before generic domains", () => {
    expect(classify("我想考过电工证然后找工作").domain).toBe("exam_certificate");
    expect(classify("我想变美也想健康一点").domain).toBe("appearance");
    expect(classify("我想家庭和睦也想亲密关系更好").domain).toBe("family_harmony");
  });

  it("caps confidence and explains conflicting multi-domain input", () => {
    const output = classify("我想赚钱也想脱单");

    expect(["wealth_income", "relationship"]).toContain(output.domain);
    expect(output.confidence).toBeLessThanOrEqual(0.7);
    expect(output.reason).toBe("multi_domain_input");
  });

  it("returns unknown with low confidence when no domain can be resolved", () => {
    const output = classify("今天外面下雨了");

    expect(output.domain).toBe("unknown");
    expect(output.confidence).toBeLessThanOrEqual(0.4);
  });

  it("reads but does not mutate conversation state", () => {
    const state = createConversationState();
    const before: IntentInput["state"] = structuredClone(state);

    classify("我很崩溃不知道怎么办", state);

    expect(state).toEqual(before);
  });
});
