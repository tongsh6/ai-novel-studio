// Contract: GET /api/provider/health
// Design: docs/design/tech-stack/05-desktop.md §5 (Tauri endpoint abstraction)

import { isCancelledError, queryOptions, type QueryClient } from "@tanstack/react-query";
import { apiBaseUrl } from "./env";
import { SETTINGS } from "./copy";

export interface ProviderHealth {
  connected: boolean;
  /** 内部 provider id：只供诊断/兼容消费，作者可见面不得直接展示。 */
  provider?: string;
  /** 内部 model id：只供诊断/兼容消费，作者可见面不得直接展示。 */
  model?: string;
  /** 作者可读 provider 名（如「本地模型」「OpenAI」；未知 provider 走统一 fallback「当前模型服务」）。 */
  provider_display_name?: string | null;
  /** 作者可读模型名；模型名不可证时为 null（作者面显示一次中性的「当前模型」）。 */
  model_display_name?: string | null;
  message?: string;
  detail?: string;
}

const PROVIDER_HEALTH_PATH = "/api/provider/health";

export function providerHealthUrl(baseUrl = apiBaseUrl): string {
  return `${baseUrl}${PROVIDER_HEALTH_PATH}`;
}

async function getProviderHealth(signal: AbortSignal): Promise<ProviderHealth> {
  try {
    const res = await fetch(providerHealthUrl(), { signal });
    if (!res.ok) throw new Error(`getProviderHealth failed: HTTP ${res.status}`);
    return (await res.json()) as ProviderHealth;
  } catch (error) {
    if (signal.aborted) throw error;
    return { connected: false, message: SETTINGS.serviceDisconnected };
  }
}

// Global provider health is a server fact, not part of a work or Run state.
// Only actual lifecycle boundaries request a fresh probe; no polling.
export const providerHealthQuery = () =>
  queryOptions({
    queryKey: ["provider-health"],
    queryFn: ({ signal }) => getProviderHealth(signal),
    enabled: false,
    staleTime: 0,
    retry: false,
  });

export async function refreshProviderHealth(client: QueryClient): Promise<void> {
  const query = providerHealthQuery();
  await client.cancelQueries({ queryKey: query.queryKey });
  try {
    await client.fetchQuery(query);
  } catch (error) {
    // A newer authoritative read replaces an in-flight probe.
    if (!isCancelledError(error)) throw error;
  }
}

/**
 * 作者面模型名：只消费 display 字段，**不回退内部 provider/model id**。
 * 缺失意味着「模型名不可证」，由调用方显示一次中性的「当前模型」。
 */
export function providerHealthName(health: Pick<ProviderHealth, "model_display_name">): string {
  return health.model_display_name ?? "";
}
