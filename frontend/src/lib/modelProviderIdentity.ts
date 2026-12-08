// Frontend provider identity whitelist shared by provider settings and context-window commands.
// Backend Gateway remains the runtime provider registry; no model/window defaults here.
export type ProviderId =
  | "lmstudio"
  | "splash"
  | "strata"
  | "anthropic"
  | "deepseek"
  | "openai"
  | "openai_subscription"
  | "minimax"
  | "minimax_cn"
  | "zhipu"
  | "kimi"
  | "gemini";

export const PROVIDER_IDS: readonly ProviderId[] = [
  "lmstudio",
  "splash",
  "strata",
  "anthropic",
  "deepseek",
  "openai",
  "openai_subscription",
  "minimax",
  "minimax_cn",
  "zhipu",
  "kimi",
  "gemini",
] as const;

// 本机推理 provider（同一类作者可见「本地模型」）。设置页把它们合并成一个服务商
// 入口，作者再在「本地推理服务」中选具体后端；新增本机后端时只扩展此集合，
// 不在设置页并列多个同名「本地模型」。
export const LOCAL_PROVIDER_IDS: readonly ProviderId[] = ["lmstudio", "splash", "strata"] as const;

export function isLocalProviderId(value: unknown): value is ProviderId {
  return typeof value === "string" && (LOCAL_PROVIDER_IDS as readonly string[]).includes(value);
}
