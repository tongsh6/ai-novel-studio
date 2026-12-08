// Contract: docs/design/acceptance/system/SU-01-model-provider.md
// Design: docs/design/ui/41-workbench-layout.md §4.2
//
// Provider settings are split deliberately:
// - backend runtime config is in-memory only;
// - non-secret desktop preferences live in Tauri app config;
// - API keys live in profile-scoped local secret storage outside the repo.

import { invoke } from "@tauri-apps/api/core";
import { apiBaseUrl } from "./env";

import { isLocalProviderId, PROVIDER_IDS, type ProviderId } from "./modelProviderIdentity";
import { normalizeContextWindow, type ContextWindowRuntime } from "./modelContextWindow";
export {
  isLocalProviderId,
  LOCAL_PROVIDER_IDS,
  PROVIDER_IDS,
  type ProviderId,
} from "./modelProviderIdentity";

export interface ProviderOption {
  context_window: ContextWindowRuntime | null;
  id: ProviderId;
  label: string;
  /** 作者可读 provider 名；作者可见面用它，不用 label（内部展示名）。 */
  display_name?: string;
  current: boolean;
  model: string | null;
  endpoint: string | null;
  requires_api_key: boolean;
  supports_api_key: boolean;
  supports_endpoint: boolean;
  supports_thinking: boolean;
  api_key_configured: boolean;
}

export interface ProviderOptionsResponse {
  /** 后端当前选中的 provider；返回无法识别的 id 时保持 null（未配置态），不伪装成某个 provider。 */
  current_provider: ProviderId | null;
  providers: ProviderOption[];
}

export interface ProviderModelOption {
  id: string;
  label: string;
  owned_by: string | null;
}

export interface ProviderModelsResponse {
  ok: boolean;
  /** 后端实际响应的 provider；未知 id 时保持 null，不伪装成某个 provider。 */
  provider: ProviderId | null;
  models: ProviderModelOption[];
  message?: string;
  detail?: string;
}

export const PURPOSE_ROUTE_KEYS = ["writer", "planner", "evaluator", "fact_inventory"] as const;

export type PurposeRouteKey = (typeof PURPOSE_ROUTE_KEYS)[number];

export interface StoredProviderPreference {
  model?: string | null;
  endpoint?: string | null;
  thinking?: "enabled" | "disabled" | null;
  reasoning_effort?: string | null;
  purpose_models?: Record<string, string> | null;
  api_key_configured?: boolean;
}

export interface StoredProviderSettings {
  selected_provider?: ProviderId | null;
  providers: Record<string, StoredProviderPreference>;
}

export type ProviderSecretStorageKind = "local_file" | "unsupported";

export interface ProviderSecretStorageStatus {
  available: boolean;
  kind: ProviderSecretStorageKind;
  platform: string;
}

export interface ProviderConfigInput {
  provider: ProviderId;
  model?: string | null;
  endpoint?: string | null;
  apiKey?: string | null;
  clearApiKey?: boolean;
  thinking?: "enabled" | "disabled" | null;
  reasoningEffort?: string | null;
  purposeModels?: Record<string, string> | null;
}

export interface ProviderConnectionResult {
  ok: boolean;
  connected?: boolean;
  provider: ProviderId;
  model?: string | null;
  message?: string;
  detail?: string;
}

export interface ModelProviderRuntimeState {
  options: ProviderOptionsResponse;
  stored: StoredProviderSettings;
  secretStorage: ProviderSecretStorageStatus;
  /** null = 后端没有可识别的当前 provider（显式未配置态），不预设任何生产 provider。 */
  selectedProvider: ProviderId | null;
}

const PROVIDER_OPTIONS_PATH = "/api/provider/options";
const PROVIDER_MODELS_PATH = "/api/provider/models";
const PROVIDER_CONFIG_PATH = "/api/provider/config";
const PROVIDER_TEST_PATH = "/api/provider/test";

function url(path: string): string {
  return `${apiBaseUrl}${path}`;
}

async function invokeTauri<T>(command: string, args?: Record<string, unknown>): Promise<T> {
  return invoke<T>(command, args);
}

export async function getProviderOptions(): Promise<ProviderOptionsResponse> {
  const res = await fetch(url(PROVIDER_OPTIONS_PATH));
  if (!res.ok) throw new Error(`getProviderOptions failed: HTTP ${res.status}`);
  return normalizeProviderOptions((await res.json()) as ProviderOptionsResponse);
}

export async function configureProvider(
  input: ProviderConfigInput,
): Promise<ProviderConnectionResult> {
  const res = await fetch(url(PROVIDER_CONFIG_PATH), {
    method: "PUT",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(toBackendPayload(input)),
  });

  const body = (await res.json()) as ProviderConnectionResult;
  if (!res.ok) throw new Error(body.message || `configureProvider failed: HTTP ${res.status}`);
  return body;
}

export async function listProviderModels(
  input: ProviderConfigInput,
): Promise<ProviderModelsResponse> {
  const res = await fetch(url(PROVIDER_MODELS_PATH), {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(toBackendPayload(input)),
  });

  const body = normalizeProviderModels((await res.json()) as ProviderModelsResponse);
  if (!res.ok) throw new Error(body.message || `listProviderModels failed: HTTP ${res.status}`);
  return body;
}

export async function testProviderConnection(
  input: ProviderConfigInput,
): Promise<ProviderConnectionResult> {
  const res = await fetch(url(PROVIDER_TEST_PATH), {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(toBackendPayload(input)),
  });

  const body = (await res.json()) as ProviderConnectionResult;
  if (!res.ok) throw new Error(body.message || `testProviderConnection failed: HTTP ${res.status}`);
  return body;
}

export async function getStoredProviderSettings(): Promise<StoredProviderSettings> {
  return normalizeStoredSettings(
    await invokeTauri<StoredProviderSettings>("get_model_provider_settings"),
  );
}

export async function getProviderSecretStorageStatus(): Promise<ProviderSecretStorageStatus> {
  return normalizeSecretStorageStatus(
    await invokeTauri<ProviderSecretStorageStatus>("get_model_provider_secret_storage_status"),
  );
}

export async function saveStoredProviderSettings(
  input: ProviderConfigInput,
): Promise<StoredProviderSettings> {
  return normalizeStoredSettings(
    await invokeTauri<StoredProviderSettings>("set_model_provider_settings", {
      input: {
        selectedProvider: input.provider,
        provider: input.provider,
        model: normalizeOptionalText(input.model),
        endpoint: normalizeOptionalText(input.endpoint),
        thinking: input.thinking ?? null,
        reasoningEffort: normalizeOptionalText(input.reasoningEffort),
        purposeModels: normalizePurposeModels(input.purposeModels),
        apiKey: normalizeOptionalText(input.apiKey),
        clearApiKey: input.clearApiKey ?? false,
      },
    }),
  );
}

export async function getStoredProviderApiKey(provider: ProviderId): Promise<string | null> {
  return await invokeTauri<string | null>("get_model_provider_api_key", { provider });
}

export async function loadAndSyncModelProviderState(): Promise<ModelProviderRuntimeState> {
  const [options, stored, secretStorage] = await Promise.all([
    getProviderOptions(),
    getStoredProviderSettings(),
    getProviderSecretStorageStatus(),
  ]);

  const selectedProvider = stored.selected_provider ?? options.current_provider;

  if (stored.selected_provider && selectedProvider) {
    const preference = stored.providers[selectedProvider] ?? {};

    await configureProvider({
      provider: selectedProvider,
      model: preference.model ?? providerOption(options, selectedProvider)?.model ?? null,
      endpoint: preference.endpoint ?? providerOption(options, selectedProvider)?.endpoint ?? null,
      thinking: preference.thinking ?? null,
      reasoningEffort: preference.reasoning_effort ?? null,
      purposeModels: preference.purpose_models ?? null,
      apiKey: await getStoredProviderApiKey(selectedProvider),
    });
  }

  return {
    options: await getProviderOptions(),
    stored,
    secretStorage,
    selectedProvider,
  };
}

export async function saveAndApplyModelProviderConfig(
  input: ProviderConfigInput,
): Promise<ModelProviderRuntimeState> {
  const stored = await saveStoredProviderSettings(input);
  const apiKey = input.clearApiKey ? null : await getStoredProviderApiKey(input.provider);

  await configureProvider({
    ...input,
    apiKey: apiKey ?? input.apiKey ?? null,
  });

  return {
    options: await getProviderOptions(),
    stored,
    secretStorage: await getProviderSecretStorageStatus(),
    selectedProvider: input.provider,
  };
}

export function providerOption(
  options: ProviderOptionsResponse,
  provider: ProviderId | "" | null | undefined,
): ProviderOption | undefined {
  if (!provider) return undefined;
  return options.providers.find((option) => option.id === provider);
}

/** 服务商下拉中代表整组本机推理的单一入口；具体后端由二级选择决定。 */
export const LOCAL_PROVIDER_GROUP = "local" as const;

export interface ProviderPickerEntry {
  /** 一级「服务商」下拉的 value；本机推理组固定为 LOCAL_PROVIDER_GROUP。 */
  value: ProviderId | typeof LOCAL_PROVIDER_GROUP;
  /** 对应 provider；本机推理组为 null（具体后端在二级选择）。 */
  provider: ProviderOption | null;
}

/**
 * 一级「服务商」选项：沿后端 registry 顺序，把全部本机推理 provider 折叠成
 * 唯一一个「本地模型」条目，避免作者看到多个同名选项。
 */
export function providerPickerEntries(options: ProviderOptionsResponse): ProviderPickerEntry[] {
  const entries: ProviderPickerEntry[] = [];
  let localGroupAdded = false;

  for (const provider of options.providers) {
    if (isLocalProviderId(provider.id)) {
      if (localGroupAdded) continue;
      localGroupAdded = true;
      entries.push({ value: LOCAL_PROVIDER_GROUP, provider: null });
      continue;
    }

    entries.push({ value: provider.id, provider });
  }

  return entries;
}

/** 本机推理服务选项（二级下拉）；顺序沿用后端 registry。 */
export function localProviderOptions(options: ProviderOptionsResponse): ProviderOption[] {
  return options.providers.filter((provider) => isLocalProviderId(provider.id));
}

/** 作者可见的 provider 名：只消费 display_name，不回退 label/model 内部值。 */
export function providerDisplayName(option: Pick<ProviderOption, "display_name">): string {
  const displayName = option.display_name?.trim();
  return displayName ? displayName : "当前模型服务";
}

export function providerNeedsApiKey(option: Pick<ProviderOption, "requires_api_key">): boolean {
  return option.requires_api_key;
}

export function isValidProviderEndpoint(endpoint: string): boolean {
  const normalized = normalizeOptionalText(endpoint);
  if (!normalized) return true;

  try {
    const parsed = new URL(normalized);
    return (parsed.protocol === "http:" || parsed.protocol === "https:") && parsed.hostname !== "";
  } catch {
    return false;
  }
}

function toBackendPayload(input: ProviderConfigInput): Record<string, unknown> {
  return {
    provider: input.provider,
    model: normalizeOptionalText(input.model),
    endpoint: normalizeOptionalText(input.endpoint),
    api_key: normalizeOptionalText(input.apiKey),
    clear_api_key: input.clearApiKey ?? false,
    thinking: input.thinking ?? null,
    reasoning_effort: normalizeOptionalText(input.reasoningEffort),
    purpose_models: normalizePurposeModels(input.purposeModels),
  };
}

function normalizeProviderOptions(raw: ProviderOptionsResponse): ProviderOptionsResponse {
  return {
    // 未知/缺失的当前 provider 保持 null：由 UI 呈现未配置态，不伪装成某个生产 provider。
    current_provider: normalizeProviderId(raw.current_provider),
    providers: (raw.providers ?? [])
      .flatMap((option) => {
        const id = normalizeProviderId(option.id);
        if (!id) return [];

        return [
          {
            ...option,
            id,
            context_window: normalizeContextWindow(option.context_window),
            model: normalizeOptionalText(option.model),
            endpoint: normalizeOptionalText(option.endpoint),
            api_key_configured: Boolean(option.api_key_configured),
          },
        ];
      })
      .filter((option, index, all) => all.findIndex((item) => item.id === option.id) === index),
  };
}

function normalizeProviderModels(raw: ProviderModelsResponse): ProviderModelsResponse {
  return {
    ok: Boolean(raw.ok),
    // 未知 provider 保持 null，不把缺失输入伪装成某个生产 provider。
    provider: normalizeProviderId(raw.provider),
    models: (raw.models ?? [])
      .flatMap((model) => {
        const id = normalizeOptionalText(model.id);
        if (!id) return [];

        return [
          {
            id,
            label: normalizeOptionalText(model.label) ?? id,
            owned_by: normalizeOptionalText(model.owned_by),
          },
        ];
      })
      .filter((model, index, all) => all.findIndex((item) => item.id === model.id) === index),
    message: normalizeOptionalText(raw.message) ?? undefined,
    detail: normalizeOptionalText(raw.detail) ?? undefined,
  };
}

function normalizeStoredSettings(raw: StoredProviderSettings): StoredProviderSettings {
  const selectedProvider = normalizeProviderId(raw.selected_provider);
  const providers: Record<string, StoredProviderPreference> = {};

  for (const [provider, preference] of Object.entries(raw.providers ?? {})) {
    const providerId = normalizeProviderId(provider);
    if (!providerId) continue;

    providers[providerId] = {
      model: normalizeOptionalText(preference.model),
      endpoint: normalizeOptionalText(preference.endpoint),
      thinking: normalizeThinking(preference.thinking),
      reasoning_effort: normalizeOptionalText(preference.reasoning_effort),
      purpose_models: normalizePurposeModels(preference.purpose_models),
      api_key_configured: Boolean(preference.api_key_configured),
    };
  }

  return { selected_provider: selectedProvider, providers };
}

function normalizeSecretStorageStatus(
  raw: ProviderSecretStorageStatus,
): ProviderSecretStorageStatus {
  const kind = raw.kind === "local_file" || raw.kind === "unsupported" ? raw.kind : "unsupported";

  return {
    available: Boolean(raw.available),
    kind,
    platform: normalizeOptionalText(raw.platform) ?? "unknown",
  };
}

function normalizeProviderId(value: unknown): ProviderId | null {
  return PROVIDER_IDS.includes(value as ProviderId) ? (value as ProviderId) : null;
}

export function normalizePurposeModels(value: unknown): Record<string, string> | null {
  if (typeof value !== "object" || value === null) return null;

  const result: Record<string, string> = {};
  for (const key of PURPOSE_ROUTE_KEYS) {
    const model = normalizeOptionalText((value as Record<string, unknown>)[key]);
    if (model) result[key] = model;
  }

  return Object.keys(result).length > 0 ? result : null;
}

function normalizeThinking(value: unknown): "enabled" | "disabled" | null {
  return value === "enabled" || value === "disabled" ? value : null;
}

function normalizeOptionalText(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}
