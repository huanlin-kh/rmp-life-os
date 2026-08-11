import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string): string {
  return readFileSync(path, "utf8");
}

const paths = {
  rationale: "docs/RMP-Life-OS-Product-Paradigm-Rationale.md",
  traceability:
    "docs/RMP-Life-OS-Product-Architecture-Implementation-Traceability.md",
} as const;

describe("Product Architecture v2.0 cross-track governance", () => {
  test("keeps paradigm rationale outside normative product authority", () => {
    const rationale = read(paths.rationale);

    expect(rationale).toContain("Authority: NON-NORMATIVE");
    expect(rationale).toContain("Implementation Authority: NONE");
    expect(rationale).toContain("范式降维打击的核心规律");
    expect(rationale).toContain(
      "不得修改、覆盖或解释替代任何 Frozen Product Architecture",
    );
  });

  test("separates architecture definition from implementation evidence", () => {
    const traceability = read(paths.traceability);

    for (const gate of [
      "Architecture",
      "Contract",
      "Runtime",
      "Test",
      "Release",
    ]) {
      expect(traceability).toContain(gate);
    }

    expect(traceability).toContain("YES / PARTIAL / NO / N/A");
    expect(traceability).toContain("冻结不等于 Runtime 完成");
    expect(traceability).toContain("Governed Personal Model Update");
    expect(traceability).toContain("Next Cycle Reads Accepted Model Version");
    expect(traceability).toContain("92% 仅表示产品架构定义与治理完成度");
  });
});
