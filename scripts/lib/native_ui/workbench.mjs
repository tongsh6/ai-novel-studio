// 原生工作台证据边界：AX 文本投影与本批完成文件的唯一生产入口。
import path from "node:path";
import os from "node:os";
import assert from "node:assert/strict";
import { jsonWrite, textOf } from "./driver.mjs";

// Only the owned isolated desktop profile, never the author's default outbox.
export function nativeOutboxPath(ready, { work_id, session_id, turn_id }) {
  assert.equal(ready.bundle_identifier, "com.ai-novel-studio.app");
  assert(/^b26-native-\d+$/.test(ready.desktop_profile));
  for (const value of [work_id, session_id, turn_id])
    assert(typeof value === "string" && /^[a-zA-Z0-9_-]+$/.test(value), "invalid outbox identity");
  return path.join(os.homedir(), "Library", "Application Support", ready.bundle_identifier,
    "profiles", ready.desktop_profile, "message-outbox", work_id, session_id, turn_id + ".json");
}

export function flatText(nodes) {
  return nodes.map(textOf).filter(Boolean).join("\n");
}

// target 由调用方的现有输入归属链绑定；完成文件只保留原件，不替代目标校验。
export function writeUiComplete(
  batchDir,
  { target, runRef, screenshots, driver = "ax-native-system-ui", scope },
) {
  jsonWrite(path.join(batchDir, "native-ui-complete.json"), {
    harness_run_ref: runRef,
    driver,
    app_bundle: target.bundle_identifier,
    input_target: target,
    screenshots,
    scope,
  });
}
