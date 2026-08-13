import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const read = (path: string) => readFileSync(path, "utf8");

describe("MVP-T06 legacy inventory", () => {
  test("binds every inventory entry to one classification and exact manifests", () => {
    const inventory = read("docs/EngineeringFoundation/MVP-T06-Legacy-Entry-Inventory.md");
    const rows = inventory.split("\n").filter((line) => /^\| [A-Z]{2}-\d{3} \|/.test(line));
    expect(rows).toHaveLength(43);
    for (const row of rows) {
      expect(row.split("|").filter(Boolean)).toHaveLength(10);
      expect(row).toMatch(/\| [A-I] \|/);
      expect(row).toMatch(/\| (High|Medium|Low) \|$/);
    }
    expect(inventory.match(/\| UD-00[235678] \|/g)).toHaveLength(6);
  });
});
