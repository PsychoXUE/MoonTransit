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
