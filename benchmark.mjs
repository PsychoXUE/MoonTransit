import assert from "node:assert/strict";

import { cpus, arch, platform } from "node:os";
import { performance } from "node:perf_hooks";


const file = new URL("./_build/js/release/build/moontransit.js", import.meta.url);
// Enter the same entry point as the offline browser build.
const argv = process.argv;
process.argv = [];
try { await import(file); } finally { process.argv = argv; }
if (argv.includes("--public")) assert.equal(globalThis.transit.full, false);
const { build, find, lines } = globalThis.transit;
assert.equal(lines.length, globalThis.transit.full ? 1478 : 20);

// Fixed workload. Expected values are [boardings, hops] or unreachable.
const queries = [
  ["罗湖", "深圳北站", "", [2, 11]],
  ["罗湖", "深圳北站", "6号线", [2, 14]],
  ["罗湖", "深圳北站", "1号线", null],
  ["联创科技园二期", "布吉", "", [2, 4]],
  ["布吉", "联创科技园二期", "", [2, 3]],
  ["龙景科技园", "坂田", "", [2, 2]],
  ["华强南", "鹿丹村", "", [2, 9]],
  ["光明大街", "圳美", "", [1, 4]],
];
for (const [a, b, closed, expected] of queries) {
  const result = JSON.parse(find(a, b, closed));
  assert.deepEqual(result && [result.rides, result.hops], expected, [a,b,closed].join("/"));
}

function measure(label, operation, count) {
  const samples = [];
  let output;
  for (let i = 0; i < 40; i++) output = operation(i);
  for (let i = 0; i < count; i++) {
    const start = performance.now();
    output = operation(i);
    samples.push(performance.now() - start);
  }
  assert.ok(output);
  samples.sort((a,b) => a-b);
  const percentile = p => samples[Math.ceil(count*p)-1].toFixed(4);
  console.log(label, count, "P50", percentile(.5), "P95", percentile(.95), "ms");
}
console.log(platform(), arch(), cpus()[0].model, process.version);
measure("network", build, 100);
measure("query", i => {
  const [a,b,c] = queries[i % queries.length];
  return find(a,b,c);
}, 400);
