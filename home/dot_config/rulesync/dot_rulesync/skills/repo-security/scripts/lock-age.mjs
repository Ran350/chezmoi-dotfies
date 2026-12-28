// package-lock.json に公開から 7 日未満の版が入っていないか調べる
// usage: node lock-age.mjs <package-lock.json> [days]
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { homedir } from "node:os";

const [file = "package-lock.json", days = "7"] = process.argv.slice(2);
const limit = Date.now() - Number(days) * 864e5;
const { packages = {} } = JSON.parse(readFileSync(file, "utf8"));

const targets = new Map();
for (const [path, pkg] of Object.entries(packages)) {
  // 自分自身・workspace・レジストリ以外の依存は対象外
  if (!path.includes("node_modules/") || pkg.link || !pkg.resolved?.startsWith("https://registry.npmjs.org/")) continue;
  const name = pkg.name ?? path.split("node_modules/").pop();
  targets.set(`${name}@${pkg.version}`, [name, pkg.version]);
}

const times = new Map();
const young = [];
for (const [id, [name, version]] of targets) {
  if (!times.has(name)) {
    // プロジェクトの .npmrc の影響を受けないよう、別の場所で実行する
    const out = execFileSync("npm", ["view", name, "time", "--json"], {
      cwd: homedir(), encoding: "utf8", maxBuffer: 1e8, stdio: ["ignore", "pipe", "ignore"],
    });
    times.set(name, JSON.parse(out));
  }
  const published = times.get(name)[version];
  if (!(Date.parse(published) <= limit)) young.push(`${id} (${published ?? "公開日不明"})`);
}
console.log(`checked ${targets.size}, young ${young.length}`);
for (const y of young) console.log(`  ${y}`);
process.exitCode = young.length ? 1 : 0;
