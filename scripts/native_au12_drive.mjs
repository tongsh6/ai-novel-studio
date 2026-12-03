// AU12 A 原生验收外部驱动：真实 Tauri 窗口（嵌入前端 + 真实 Phoenix + slice_verify provider）。
//
// 通过 macOS AX/CGEvent 操作真实窗口，路径与浏览器 canonical driver 同义：
// 打开工作台 → 选中作品 → 打开档案/概览 → 点击「提出立项修订」→ pending 候选
// → 点击「采纳为全书规划」→ works.main_goal 回写 → 概览显示新值。
// 证据由 scripts/native_au12_evidence.mjs 只读核验；产品代码不读取本文件。
// 用法：node scripts/native_au12_drive.mjs <batch-run-dir>
import path from "node:path";
import { fileURLToPath } from "node:url";
import { readJson, sleep, pressKey, isMainComposer, textOf, composerExpectation } from "./lib/native_ui/driver.mjs";
import {
  NativeScenarioHarness,
  ROOT,
  ensureWorkSelected,
  frameBody,
  runEvidenceMode,
} from "./lib/native_ui/scenario_driver.mjs";

import { reviewView } from "./native_au12_evidence.mjs";

const dir = path.resolve(process.argv[2] ?? "");
if (!dir) {
  console.error("usage: node scripts/native_au12_drive.mjs <batch-run-dir>");
  process.exit(64);
}
const EVIDENCE = path.join(ROOT, "scripts/native_au12_evidence.mjs");
const harness = new NativeScenarioHarness(dir);

const clickByTitle = (title, label) => {
  const nodes = harness.dumpNodes();
  const button = harness.findButton(nodes, title);
  if (button) {
    harness.safeClick(button, label);
    return true;
  }
  const node = nodes.find((candidate) =>
    (candidate.role === "AXButton" || candidate.role === "AXStaticText") &&
    (candidate.title === title || candidate.value === title));
  if (!node) return false;
  harness.safeClick(node, label);
  return true;
};

const openArchiveOverview = async (label) => {
  const opened = await harness.runStep("maintenance", `open_archive:${label}`, async () => {
    if (!clickByTitle("打开档案", `open_archive:${label}`)) {
      throw new Error(`open_archive_button_missing:${label}`);
    }
    return harness.pollAx(
      (text) => text.includes("立项设定") && text.includes("概览"),
      30_000,
      `archive_open:${label}`,
    );
  });
  await harness.runStep("maintenance", `overview_tab:${label}`, async () => {
    clickByTitle("概览", `overview_tab:${label}`);
    return harness.pollAx((text) => text.includes("立项设定"), 20_000, `overview:${label}`);
  });
  return opened;
};

async function newSession(workId, previousSession, label, screenshot) {
  return harness.runStep("maintenance", label, async () => {
    const startedAt = harness.nowIso();
    const summary = harness.dumpNodes().find(node => node.role === "AXDisclosureTriangle" && node.title === "会话");
    if (!summary) throw new Error("session_rail_summary_not_found");
    if (!harness.findButton(harness.dumpNodes(), "新建会话")) {
      harness.safeClick(summary, "session_rail");
      await harness.pollAx((_text, nodes) => Boolean(harness.findButton(nodes, "新建会话")),
        20_000, "session_rail_expanded");
    }
    if (!clickByTitle("新建会话", "create_fresh_session")) throw new Error("session_create_button_missing");
    const join = await harness.pollWire(wire => wire.find(record =>
      record.direction === "sent" && record.at >= startedAt && record.frame?.[3] === "phx_join" &&
      record.frame?.[4]?.work_id === workId &&
      record.frame?.[4]?.session_id && record.frame[4].session_id !== previousSession), 45_000, "fresh_session_join");
    const sessionId = frameBody(join).session_id;
    await harness.pollWire(wire => wire.find(record =>
      record.direction === "received" && record.at >= join.at &&
      record.frame?.[1] === join.frame[1] && record.frame?.[2] === join.frame[2] &&
      record.frame?.[3] === "phx_reply" && record.frame?.[4]?.status === "ok"), 30_000, "fresh_session_join_ack");
    await harness.rawWaitInputReady("fresh_session_ready", 45_000);
    await harness.pollAx(text => text.includes("同步已连接"), 30_000, "fresh_session_connected");
    const nodes = harness.dumpNodes();
    if (harness.findButton(nodes, "新建会话")) {
      const rail = nodes.find(node => node.role === "AXDisclosureTriangle" && node.title === "会话");
      if (rail) harness.safeClick(rail, "session_rail_collapse");
    }
    if (screenshot) harness.capture(screenshot);
    return sessionId;
  });
}

function clickRequired(title,label) {
  if (!clickByTitle(title,label)) throw new Error("missing_visible_button:"+label);
}

async function openLedger(target,label) {
  return harness.runStep("maintenance","open_ledger:"+label,async()=>{
    const start=harness.nowIso();
    clickRequired("打开档案",label);
    const {nodes}=await harness.pollAx((_t,n)=>n.some(item=>
      ["AXButton","AXRadioButton","AXTab","AXStaticText"].includes(item.role) && textOf(item).startsWith("脉络")),25_000,label);
    const tab=nodes.find(item=>["AXButton","AXRadioButton","AXTab","AXStaticText"].includes(item.role) && textOf(item).startsWith("脉络"));
    harness.safeClick(tab,label+":ledger");
    await harness.pollAx((_t,n)=>Boolean(harness.findButton(n,"发起全书审读")),25_000,label);
    return harness.pollWire(wire=>reviewView(wire,target,start),25_000,label+":scope");
  });
}

async function editComposer(text,label) {
  const {nodes}=await harness.pollAx((_t,n)=>Boolean(harness.findComposer(n)),25_000,label);
  const composer=harness.findComposer(nodes);
  const input=harness.ensureInput(), expected=composerExpectation(composer);
  input.activate();
  input.focus(composer.path,expected);
  if (composer.value) input.clear(expected);
  if (text) input.type(text,expected);
  await harness.pollAx((_t,n)=>n.some(v=>isMainComposer(v) && v.value===text),20_000,label+":bytes");
}

async function driveFindingRevision(config,otherSession) {
  const target=config.finding;
  await ensureWorkSelected(harness,target.work_title,"finding:source");
  await harness.runStep("input","keep_unsent_draft",()=>editComposer(target.draft,"finding:draft"));
  const initial=await openLedger(target,"review_start");
  if(initial.report || initial.revision_follow_ups.length) throw new Error("review_seed_contains_prepared_finding");
  await harness.runStep("turn","scan_ordinary_finding",async()=>{
    const start=harness.nowIso();
    clickRequired("发起全书审读","start_review");
    return harness.pollWire(wire=>wire.find(row=>row.at>=start && row.direction==="received" &&
      row.frame?.[3]==="turn_result" && frameBody(row).session_id===target.session_id &&
      frameBody(row).agent_run?.profile_ref==="ledger_reconciliation_v1" && frameBody(row).status==="completed"),90_000,"review_completed");
  });
  const active=await openLedger(target,"adjudicate");
  const report=active.report, finding=report?.findings?.[0];
  if(report?.findings?.length!==1 || finding.rule!=="volume_plan_mismatch") throw new Error("ordinary_last_finding_missing");
  runEvidenceMode(EVIDENCE,"capture",dir,["finding-before"]);
  const applied=await harness.runStep("ack","adjudicate_with_unsent_draft",async()=>{
    clickRequired("修订设定","adjudicate_revise_design");
    return harness.pollWire(wire=>wire.find(row=>row.direction==="received" && row.frame?.[3]==="action_result" &&
      frameBody(row).report_id===report.id && frameBody(row).action_type==="adjudicate_finding" &&
      frameBody(row).disposition==="revise_design" && frameBody(row).status==="applied"),30_000,"finding_receipt");
  });
  const receiptId=frameBody(applied).receipt_id;
  await harness.runStep("maintenance","retain_unsent_draft",async()=>{
    await harness.pollAx((_t,n)=>n.some(v=>isMainComposer(v) && v.value===target.draft) &&
      !harness.findButton(n,"关闭档案"),30_000,"unsent_draft_preserved");
    harness.capture("05-original-draft");
    await editComposer("","clear_own_draft");
  });
  await ensureWorkSelected(harness,config.target.work_title,"finding:other-work");
  const other=await openLedger({...config.target,session_id:otherSession},"foreign_work");
  if(other.revision_follow_ups.length) throw new Error("receipt_leaked_to_other_work");
  harness.capture("06-other-work");
  clickRequired("关闭档案","close_other_work");
  await ensureWorkSelected(harness,target.work_title,"finding:return");
  await harness.runStep("restore","relaunch_finding_work",()=>harness.rawCloseAppAndRelaunch());
  await harness.runStep("maintenance","finding_workbench_restored",()=>harness.rawWaitWorkbenchSettled("finding:restored"));
  await ensureWorkSelected(harness,target.work_title,"finding:restored");
  const restored=await openLedger(target,"restored_receipt");
  if (restored.report || !restored.revision_follow_ups.some(r=>r.receipt_id===receiptId)) throw new Error("accepted_report_receipt_not_restored");
  const prepare=async(label)=>{
    await harness.runStep("maintenance",label,async()=>{
      await harness.pollAx((text,n)=>text.includes(finding.signal) && Boolean(harness.findButton(n,"准备修订")),30_000,label);
      clickRequired("准备修订",label);
      await harness.pollAx((_t,n)=>n.some(v=>isMainComposer(v) && v.value.includes(finding.signal)) &&
        Boolean(harness.findButton(n,"开始新讨论")),30_000,label+":editable");
    });
  };
  await prepare("prepare_restored_finding");
  await harness.runStep("maintenance","detach_prepared_finding",async()=>{
    const starter=harness.findComposer(harness.dumpNodes()).value;
    clickRequired("解除修订来源，返回原输入方式","detach_finding");
    await harness.pollAx((_t,n)=>n.some(v=>isMainComposer(v) && v.value===starter) &&
      !harness.findButton(n,"解除修订来源，返回原输入方式"),30_000,"detached_with_bytes");
    harness.capture("07-detached");
    await editComposer("","clear_detached_text");
  });
  await openLedger(target,"reopen_receipt");
  await prepare("prepare_finding_again");
  harness.capture("08-finding-goal");
  await harness.runStep("input","edit_finding_goal",()=>editComposer(target.edited,"edited_finding_text"));
  harness.capture("09-edited-finding");
  runEvidenceMode(EVIDENCE,"capture",dir,["finding-restored"]);
  const sent=await harness.runStep("input","submit_finding_goal",async()=>{
    const start=harness.nowIso();
    clickRequired("开始新讨论","send_edited_goal");
    return harness.pollWire(wire=>wire.find(row=>row.at>=start && row.direction==="sent" &&
      row.frame?.[3]==="user_message" && frameBody(row).text===target.edited),30_000,"finding_sent");
  });
  const delivered=await harness.runStep("turn","finding_outcome",()=>harness.pollWire(wire=>wire.find(row=>
    row.at>=sent.at && row.direction==="received" && row.frame?.[3]==="turn_result" &&
    frameBody(row).turn_id===frameBody(sent).turn_id && frameBody(row).adoption_state?.pending?.length),90_000,"finding_result"));
  const candidate=frameBody(delivered).adoption_state.pending[0];
  const body=candidate.payload.items[0].body;
  await harness.runStep("maintenance","finding_candidate_visible",()=>harness.pollAx(t=>t.includes(body),30_000,"finding_candidate"));
  harness.capture("10-review-candidate");
  runEvidenceMode(EVIDENCE,"capture",dir,["finding-after"]);
  const nextSession=await newSession(target.work_id,target.session_id,"fresh_session_after_finding",null);
  const fresh=await openLedger({...target,session_id:nextSession},"foreign_session");
  if(fresh.revision_follow_ups.length) throw new Error("receipt_leaked_to_other_session");
  harness.capture("11-other-session");
  return {receipt_id:receiptId,report_id:report.id,source_session:target.session_id,
    sent_turn:frameBody(sent).turn_id,fresh_session:nextSession};
}

async function run() {
  runEvidenceMode(EVIDENCE, "prepare", dir);
  const config = readJson(path.join(dir, "native-au12-config.json"));

  await harness.runStep("maintenance", "launch_app", () => harness.rawLaunchApp());
  await harness.runStep("maintenance", "workbench_ready:initial", () =>
    harness.rawWaitWorkbenchSettled("initial"),
  );
  await ensureWorkSelected(harness, config.target.work_title, "initial");
  harness.capture("01-workbench");
  runEvidenceMode(EVIDENCE, "capture", dir, ["start"]);

  await openArchiveOverview("initial");

  // 档案入口准备作者可编辑的新目标，不得自行提交或指定旧规划流程。
  const beforePrepare = harness.transport().filter((record) =>
    record.direction === "sent" && record.frame?.[3] === "user_message").length;
  await harness.runStep("maintenance", "prepare_goal_from_overview", async () => {
    if (!clickByTitle("提出立项修订", "revise_button")) {
      throw new Error("profile_revise_button_missing");
    }
    await harness.pollAx(
      (text, nodes) => text.includes("新讨论：编辑并发送后才会开始") &&
        nodes.some((node) => isMainComposer(node) && node.value === config.user_text) &&
        harness.findButton(nodes, "开始新讨论")?.enabled !== false &&
        Boolean(harness.findButton(nodes, "开始新讨论")),
      30_000,
      "profile_goal_draft_visible",
    );
    harness.capture("01b-goal-draft");
    if (harness.transport().filter((record) =>
      record.direction === "sent" && record.frame?.[3] === "user_message").length !== beforePrepare) {
      throw new Error("profile_goal_preparation_sent_message");
    }
  });
  const sent = await harness.runStep("input", "submit_prepared_goal", async () => {
    if (!clickByTitle("开始新讨论", "submit_goal")) {
      throw new Error("profile_goal_submit_missing");
    }
    return harness.pollWire(
      (wire) =>
        wire.find((record) => {
          const frame = Array.isArray(record.frame) ? record.frame : null;
          const body = frame?.[4] ?? {};
          return record.direction === "sent" && frame?.[3] === "user_message" &&
            body.work_id === config.target.work_id &&
            body.text === config.user_text && body.generate_micro_plan === false;
        }) ?? null,
      30_000,
      "profile_revise_user_message",
    );
  });
  const sentBody = frameBody(sent);
  const turnRecord = await harness.runStep("turn", "pending_candidate", () =>
    harness.pollWire(
      (wire) =>
        wire.find((record) => {
          const frame = Array.isArray(record.frame) ? record.frame : null;
          const body = frame?.[4] ?? {};
          return record.direction === "received" && frame?.[3] === "turn_result" &&
            body.turn_id === sentBody.turn_id &&
            (body.adoption_state?.pending ?? []).some(
              (entry) => entry.artifact_type === "work_skeleton_suggestion",
            );
        }) ?? null,
      120_000,
      "pending_candidate",
    ),
  );
  const pendingTurn = frameBody(turnRecord);
  const pending = (pendingTurn.adoption_state?.pending ?? []).find(
    (entry) => entry.artifact_type === "work_skeleton_suggestion");
  const item = pending?.payload?.items?.[0] ?? pending?.items?.[0] ?? null;
  await harness.runStep("maintenance", "pending_visible", () =>
    harness.pollAx(
      (text) => text.includes("全书规划建议") && text.includes("采纳为全书规划"),
      60_000,
      "pending_visible",
    ),
  );
  harness.capture("02-pending");

  // 真实作者动作：采纳为全书规划 → action_result accepted → artifact_adopted turn。
  await harness.runStep("adoption", "accept_profile_revision", async () => {
    if (!clickByTitle("采纳为全书规划", "accept_revision")) {
      throw new Error("accept_profile_revision_button_missing");
    }
    return harness.pollWire(
      (wire) =>
        wire.find((record) => {
          const frame = Array.isArray(record.frame) ? record.frame : null;
          const body = frame?.[4] ?? {};
          return record.direction === "received" && frame?.[3] === "action_result" &&
            body.status === "accepted" && body.action_type === "adopt";
        }) ?? null,
      60_000,
      "accept_action_result",
    );
  });
  const adopted = await harness.runStep("ack", "adoption_turn_result", () =>
    harness.pollWire(
      (wire) =>
        wire.find((record) => {
          const frame = Array.isArray(record.frame) ? record.frame : null;
          const body = frame?.[4] ?? {};
          return record.direction === "received" && frame?.[3] === "turn_result" &&
            body.truthfulness?.artifact_adopted === true;
        }) ?? null,
      120_000,
      "adoption_turn_result",
    ),
  );

  // 关闭档案再重新打开概览，确认作者可见值同源更新。
  await harness.runStep("maintenance", "close_archive", async () => {
    clickByTitle("关闭档案", "close_archive");
    await sleep(500);
    try { pressKey(harness.APP, "escape"); } catch { /* no dialog */ }
    return true;
  });
  await openArchiveOverview("after_adoption");
  await harness.runStep("maintenance", "adopted_value_visible", () =>
    harness.pollAx((text) => text.includes(config.expected.value), 45_000, "adopted_value_visible"),
  );
  harness.capture("03-adopted-overview");

  // 采纳后真实新请求：模型上下文必须消费新的 works.main_goal（不是只写库）。
  await harness.runStep("maintenance", "close_archive_after_read", async () => {
    clickByTitle("关闭档案", "close_archive_after_read");
    await sleep(500);
    await harness.pollAx((text) => text.includes("发送"), 20_000, "workbench_after_read");
    return true;
  });
  // Keep the original independent fresh-session consumer obligation.
  const newSessionId = await newSession(config.target.work_id,sentBody.session_id,"new_session_after_adoption","03b-fresh-session");
  const followupSent = await harness.runStep("input", "followup_after_adoption", () =>
    harness.rawTypeAndSend("请围绕刚刚修订的主线目标，继续推进下一段冲突。", "followup"),
  );
  const followupTurnId = String(frameBody(followupSent)?.turn_id ?? "");
  if (frameBody(followupSent)?.session_id !== newSessionId) throw new Error("followup_wrong_session");
  const followupTurn = await harness.runStep("turn", "followup_turn_result", () =>
    harness.pollWire(
      (wire) =>
        wire.find((record) => {
          const frame = Array.isArray(record.frame) ? record.frame : null;
          const body = frame?.[4] ?? {};
          return record.direction === "received" && frame?.[3] === "turn_result" &&
            body.turn_id === followupTurnId && body.assistant_message != null;
        }) ?? null,
      120_000,
      "followup_turn_result",
    ),
  );
  harness.capture("04-followup");
  runEvidenceMode(EVIDENCE, "capture", dir, ["final"]);

  const finding = await driveFindingRevision(config,newSessionId);
  const adoptedBody = frameBody(adopted);
  harness.writeDriverLog("native-au12-driver-log.json", {
    slice_id: config.slice_id,
    finding,
    provider: harness.provider,
    work_id: config.target.work_id,
    work_title: config.target.work_title,
    user_message_turn_id: sentBody.turn_id,
    pending_turn_id: pendingTurn.turn_id,
    adopted_turn_id: adoptedBody.turn_id,
    followup_turn_id: followupTurnId,
    followup_session_id: newSessionId,
    followup_turn_id_echo: frameBody(followupTurn)?.turn_id,
    pending_field: item?.skeleton_field,
    pending_value: item?.skeleton_value,
    adopted_value_visible: true,
  });
  harness.writeUiComplete(config.slice_id);
  console.log(
    `AU12 原生驱动完成: work=${config.target.work_id} turn=${sentBody.turn_id} ` +
      `adopted_turn=${adoptedBody.turn_id} followup_turn=${followupTurnId} ` +
      `screenshots=${harness.screenshots.length}`,
  );
}

run().catch((error) => harness.fail(error));
