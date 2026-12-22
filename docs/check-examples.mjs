import { readFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { strict as assert } from "node:assert";
import { fileURLToPath } from "node:url";

const cwd = fileURLToPath(new URL("../", import.meta.url));
const readme = readFileSync(new URL("../README.md", import.meta.url), "utf8").replaceAll("\r", "");
const queries = [...readme.matchAll(/^moon run \. -- (.+)$/gm)];
const expected = [...readme.matchAll(/```text\n([\s\S]*?)\n```/g)]
  .flatMap(m => m[1].split("\n"));
assert.ok(queries.length > 0);
assert.equal(queries.length, expected.length);
for (const [i, [, args]] of queries.entries()) {
  const actual = execFileSync("moon", ["run", ".", "--", ...args.split(" ")], {
    cwd, encoding: "utf8", timeout: 60000,
  }).trim();
  assert.equal(actual, expected[i], args);
}
console.log("Verified", queries.length, "README queries");

const testSource = readFileSync(new URL("../route_wbtest.mbt", import.meta.url), "utf8").replaceAll("\r", "");
const examples = [...readme.matchAll(/^```moonbit\n([\s\S]*?)\n```/gm)];
assert.ok(examples.length > 0);
for (const [, block] of examples) {
  assert.ok(testSource.includes(block), "MoonBit example differs from the tested source");
}
const sections = [...readme.matchAll(/^## (.+)$/gm)].map(m => m[1]);
const toc = [...readme.matchAll(/^- \[([^\]]+)\]\(#([^)]+)\)$/gm)];
assert.deepEqual(toc.map(m => m[2]), sections.filter(s => !["项目概述", "目录"].includes(s)));
console.log("Verified", examples.length, "MoonBit example and", toc.length, "section links");
