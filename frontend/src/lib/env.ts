/**
 * 桌面运行环境与端点配置
 *
 * 规则来源：docs/design/tech-stack/05-desktop.md §5
 * 引用：AGENTS.md § 桌面优先（Desktop-First）
 *
 * 端口配置：见 frontend/.env（VITE_API_ENDPOINT, VITE_WS_ENDPOINT）与 frontend/.env.production
 */

function detectTauri(): boolean {
  if (typeof window === "undefined") return false;

  const candidate = window as unknown as Record<string, unknown>;
  return "__TAURI__" in candidate || "__TAURI_INTERNALS__" in candidate;
}

export const isTauri: boolean = detectTauri();

const DEFAULT_WS_HOST = "ws://localhost:4657/socket";

function configuredEnvValue(value: string | undefined): string | undefined {
  const trimmed = value?.trim();
  return trimmed ? trimmed : undefined;
}

const configuredApiEndpoint = configuredEnvValue(import.meta.env.VITE_API_ENDPOINT);
const configuredWsEndpoint = configuredEnvValue(import.meta.env.VITE_WS_ENDPOINT);

/**
 * API 基础 URL
 * 开发态默认使用同源相对路径（Vite proxy → 4657），打包生产态经 VITE_API_ENDPOINT 直连 sidecar（4658）。
 */
export const apiBaseUrl: string = configuredApiEndpoint ?? "";

/**
 * WebSocket 基础 URL
 * 直连桌面后端 Phoenix Socket（配置值优先，开发态兜底 ws://localhost:4657/socket）。
 */
export const wsBaseUrl: string = configuredWsEndpoint ?? DEFAULT_WS_HOST;
