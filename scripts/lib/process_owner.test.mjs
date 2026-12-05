// Real process-tree tests; only ordinary temporary text files are used.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const win = process.platform === "win32";
const binary = process.env.NOVEL_PROCESS_OWNER_TEST_BIN ||
  path.join(root, "frontend/src-tauri/target/process-owner", "novel-process-owner" + (win ? ".exe" : ""));

const leaf = `const fs=require("node:fs");
const [dir]=process.argv.slice(1);
fs.openSync(dir+"/held.txt","r");
fs.writeFileSync(dir+"/leaf.pid",String(process.pid));
setInterval(()=>{},1000);`;
const payload = `const fs=require("node:fs");
const {spawn}=require("node:child_process");
const [dir,mode,leaf]=process.argv.slice(1);
fs.writeFileSync(dir+"/root.pid",String(process.pid));
const child=spawn(process.execPath,["-e",leaf,dir],{stdio:"ignore"});
child.unref();
setInterval(()=>{if(mode==="exit" && fs.existsSync(dir+"/leaf.pid"))process.exit(7)},25);`;
const host = `const fs=require("node:fs");
const {spawn}=require("node:child_process");
const [bin,dir,mode,payload,leaf,protocol]=process.argv.slice(1);
const controlled=protocol==="controlled";
const args=controlled?["--supervise",String(process.pid),dir,"--"]:["--owned-process-supervisor"];
const child=spawn(bin,[...args,process.execPath,"-e",payload,dir,mode,leaf],
{stdio:[controlled?"ignore":"pipe","ignore","inherit"],windowsHide:true,detached:controlled&&process.platform!=="win32"});
fs.writeFileSync(dir+"/supervisor.pid",String(child.pid));
if(controlled)fs.writeFileSync(dir+"/start","");
const tick=setInterval(()=>{
 if(fs.existsSync(dir+"/request-stop")){
  clearInterval(tick);
  if(controlled)fs.writeFileSync(dir+"/stop","");else child.stdin.end();
 }
},25);
child.on("error",()=>process.exit(126));
child.on("exit",(code,signal)=>{
 clearInterval(tick);
 fs.writeFileSync(dir+"/result",JSON.stringify({code,signal}));
 process.exit(0);
});`;

function alive(pid) {
  if (!Number.isSafeInteger(pid) || pid <= 0) return false;
  if (!win) {
    const r = spawnSync("ps", ["-o", "stat=", "-p", String(pid)], { encoding: "utf8" });
    if (r.status === 0) return !r.stdout.trim().startsWith("Z");
    if (r.status === 1 && !r.stdout.trim()) return false;
    throw new Error("cannot observe process state: " + r.stderr);
  }
  try { process.kill(pid, 0); return true; }
  catch (error) { if (error.code === "ESRCH") return false; throw error; }
}
async function until(fn, description, ms = 15000) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    if (fn()) return;
    await new Promise(r => setTimeout(r, 30));
  }
  assert.fail("timeout: " + description);
}

for (const protocol of win ? ["controlled"] : ["pipe", "controlled"]) {
 for (const scenario of ["root-exit", "explicit-stop", "parent-crash"]) {
  test("native owner " + protocol + ": " + scenario, { timeout: 45000 }, async t => {
    assert.ok(fs.existsSync(binary), "build native owner before running this suite");
    const dir = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), "novel-process-owner-")));
    fs.writeFileSync(path.join(dir, "held.txt"), "ordinary text, not a database");
    const file = name => path.join(dir, name);
    const readPid = name => fs.existsSync(file(name)) ? Number(fs.readFileSync(file(name), "utf8")) : 0;
    const pids = () => ["root.pid", "leaf.pid", "supervisor.pid"].map(readPid).filter(n => n > 0);
    const child = spawn(process.execPath, ["-e", host, binary, dir,
      scenario === "root-exit" ? "exit" : "hold", payload, leaf, protocol],
      { stdio: ["ignore", "ignore", "inherit"], windowsHide: true });
    const ended = new Promise((resolve, reject) => {
      child.once("error", reject);
      child.once("exit", (code, signal) => resolve({code, signal}));
    });
    t.after(async () => {
      if (child.exitCode === null && child.signalCode === null) {
        child.kill("SIGKILL");
      }
      await ended.catch(() => {});
      // On assertion failure, retain control files until the same owner drains.
      if (protocol === "controlled") fs.writeFileSync(file("stop"), "");
      await until(() => pids().every(pid => !alive(pid)), "test-owned processes ended");
      fs.rmSync(dir, { recursive: true, force: true });
    });

    await until(() => readPid("leaf.pid") > 0, "real descendant started");
    if (scenario !== "root-exit") {
      assert.ok(alive(readPid("leaf.pid")), "descendant is really running");
      if (scenario === "explicit-stop") fs.writeFileSync(file("request-stop"), "");
      else assert.equal(child.kill("SIGKILL"), true);
    }
    await ended;
    await until(() => pids().every(pid => !alive(pid)), "entire tree drained");
    if (protocol === "controlled") {
      assert.equal(fs.readFileSync(file("drained"), "utf8"),
        "novel-process-owner/v1\npid=" + readPid("supervisor.pid") + "\nstate=drained\n");
    }
    if (scenario !== "parent-crash") {
      const result = JSON.parse(fs.readFileSync(file("result"), "utf8"));
      assert.deepEqual(result, {code: scenario === "root-exit" ? 7 : 143, signal: null});
    }
  });
 }
}
