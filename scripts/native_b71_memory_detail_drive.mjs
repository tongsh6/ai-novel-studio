// B71 记忆详情/列表 P0 泄漏回归原生驱动（journey=memory-detail）。
//
// 真实 Tauri 页面：工作台 → 打开「作品档案」→ 切换到「记忆」tab（记忆治理）→ 点击「查看详情」→ 采集 AX/文本。
// 判据与采集分离（authoring_memory_detail_evidence）；本驱动只负责像作者一样导航与取证。
import path from "node:path";
import { readJson } from "./lib/native_ui/driver.mjs";
import {
  NativeScenarioHarness,
  ROOT,
  ensureWorkSelected,
  runEvidenceMode,
} from "./lib/native_ui/scenario_driver.mjs";
import { logs } from "./lib/native_ui/scenario_evidence.mjs";

const dir = path.resolve(process.argv[2] ?? "");
if (!dir) {
  console.error("usage: node scripts/native_b71_memory_detail_drive.mjs <batch-run-dir>");
  process.exit(64);
}

const evidence = path.join(ROOT, "scripts/native_b71_evidence.mjs");
const harness = new NativeScenarioHarness(dir);
const READY_TIMEOUT_MS = Number(process.env.B71_MEMORY_DETAIL_READY_TIMEOUT_MS ?? 180_000);
const FLOW_LABEL = "b71-memory-detail";

function textOf(node) {
  return `${node?.title ?? ""} ${node?.desc ?? ""} ${node?.value ?? ""}`;
}

function findArchiveOpenButton(nodes) {
  return (
    nodes.find(
      (node) =>
        node?.role === "AXButton" &&
        (node.title === "打开档案" || node.desc === "打开档案" || textOf(node).includes("打开档案")),
    ) ?? null
  );
}

function findMemoryTab(nodes) {
  const roles = new Set(["AXTab", "AXRadioButton", "AXButton"]);
  const matches = nodes.filter((node) => {
    if (!roles.has(node?.role)) return false;
    const raw = (node?.title ?? node?.value ?? node?.desc ?? "").trim();
    return raw === "记忆" || /^记忆\s*\(\d+\)$/u.test(raw);
  });
  return matches.at(-1) ?? null;
}

function findViewDetailButton(nodes) {
  return (
    nodes.find(
      (node) =>
        node?.role === "AXButton" &&
        (node.title === "查看详情" || textOf(node).includes("查看详情")),
    ) ?? null
  );
}

async function openMemoryPage(attempts) {
  let nodes = harness.dumpNodes();
  const archiveAlreadyOpen = nodes.some(
    (node) => node?.role === "AXStaticText" && textOf(node).includes("作品档案"),
  );
  if (!archiveAlreadyOpen) {
    const openBtn = findArchiveOpenButton(nodes);
    attempts.push({
      step: "find_archive_open",
      ok: Boolean(openBtn),
      role: openBtn?.role ?? null,
      title: openBtn?.title ?? null,
    });
    if (!openBtn) throw new Error("archive_open_button_not_found");
    await harness.runStep("maintenance", "open_archive_panel", () => {
      harness.safeClick(openBtn, `${FLOW_LABEL}:open_archive`);
    });
    await harness.pollAx(
      (text) => text.includes("作品档案"),
      20_000,
      `${FLOW_LABEL}:archive_panel_ready`,
    );
    nodes = harness.dumpNodes();
  }

  const tab = findMemoryTab(nodes);
  attempts.push({
    step: "find_memory_tab",
    ok: Boolean(tab),
    role: tab?.role ?? null,
    title: tab?.title ?? null,
  });
  if (!tab) throw new Error("memory_tab_not_found");
  await harness.runStep("maintenance", "open_memory_tab", () => {
    harness.safeClick(tab, `${FLOW_LABEL}:open_memory_tab`);
  });
  await harness.pollAx(
    (text) => text.includes("记忆治理"),
    20_000,
    `${FLOW_LABEL}:memory_list_ready`,
  );
  attempts.push({ step: "memory_list_ready", ok: true });
}

async function openMemoryDetail(attempts) {
  await harness.runStep("maintenance", "select_memory_detail", () => {
    const nodes = harness.dumpNodes();
    const button = findViewDetailButton(nodes);
    attempts.push({
      step: "find_memory_detail_button",
      ok: Boolean(button),
      role: button?.role ?? null,
      title: button?.title ?? null,
    });
    if (!button) throw new Error("memory_detail_button_not_found");
    harness.safeClick(button, `${FLOW_LABEL}:select_memory`);
  });
  await harness.pollAx(
    (text) => text.includes("记忆详情"),
    20_000,
    `${FLOW_LABEL}:memory_detail_ready`,
  );
  attempts.push({ step: "memory_detail_ready", ok: true });
}

async function run() {
  runEvidenceMode(evidence, "prepare", dir);
  const config = readJson(path.join(dir, "native-b71-config.json"));
  if (config.journey !== "memory-detail") throw new Error(`memory-detail driver 只接受 journey=memory-detail，实测: ${config.journey}`);
  if (config.provider !== "slice_verify") throw new Error(`memory-detail driver 只接受确定性 slice_verify，实测: ${config.provider}`);

  let driverLog = null;
  try {
    await harness.runStep("maintenance", "launch_app", () => harness.rawLaunchApp());
    await harness.runStep("maintenance", "workbench_ready", () =>
      harness.rawWaitWorkbenchSettled(FLOW_LABEL, READY_TIMEOUT_MS),
    );
    await ensureWorkSelected(harness, config.target.work_title, FLOW_LABEL);
    harness.capture("01-workbench");
    runEvidenceMode(evidence, "capture", dir, ["start"]);

    const attempts = [];
    await openMemoryPage(attempts);
    harness.capture("memory-list");
    runEvidenceMode(evidence, "capture", dir, ["memory-list"]);

    await openMemoryDetail(attempts);
    harness.capture("memory-detail");
    runEvidenceMode(evidence, "capture", dir, ["memory-detail"]);

    const rows = (() => {
      try {
        const db = null; // 纯 UI 驱动不读 DB；记忆行数由页面列表可见证据判定。
        void db;
        return null;
      } catch {
        return null;
      }
    })();

    const termination = {
      at: harness.nowIso(),
      llm_calls: logs(path.join(dir, "llm-calls")).length,
    };
    harness.capture("final");
    runEvidenceMode(evidence, "capture", dir, ["final"]);
    driverLog = {
      slice_id: config.slice_id,
      provider: "slice_verify",
      journey: "memory-detail",
      navigation: attempts,
      memory_rows: rows,
      termination,
    };
    harness.writeDriverLog("native-b71-driver-log.json", driverLog);
    console.log(`B71 memory-detail 驱动完成: attempts=${attempts.length} llm_calls=${termination.llm_calls}`);
  } finally {
    harness.writeUiComplete(config.slice_id);
  }
}

await harness.runJourney(run);
