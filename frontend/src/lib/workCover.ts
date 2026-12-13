// Design: docs/design/tech-stack/05-desktop.md，docs/design/ui/43-structure-panel.md §4.1
import { invoke } from "@tauri-apps/api/core";
import { isTauri } from "./env";
import { PROFILE } from "./copy";

// 图片始终由原生选择器提供。保持原件的尺寸和字节，不把本地路径交给服务端。
export async function pickWorkCover() {
  if (!isTauri) throw new Error(PROFILE.imageError);
  const buffer = await invoke<ArrayBuffer>("pick_work_cover", { title: PROFILE.chooseCover });
  const bytes = new Uint8Array(buffer);
  if (!bytes.length) return null;
  const media = bytes[0] === 137 ? "png" : bytes[0] === 255 ? "jpeg" : "webp";
  const chunks: string[] = [];
  for (let i = 0; i < bytes.length; i += 8192)
    chunks.push(String.fromCharCode(...bytes.subarray(i, i + 8192)));
  const url = "data:image/" + media + ";base64," + btoa(chunks.join(""));
  const preview = new Image();
  preview.src = url;
  await preview.decode();
  return url;
}
