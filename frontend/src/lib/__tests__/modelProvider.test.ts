// Contract: docs/design/acceptance/system/SU-01-model-provider.md
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

import { QueryClient, QueryObserver } from "@tanstack/react-query";
import { providerHealthQuery, refreshProviderHealth } from "../providerHealth";

interface DesktopStoreMock {
  settings: {
    selected_provider: string | null;
    providers: Record<string, Record<string, unknown>>;
  };
  apiKeys: Record<string, string>;
  secretStorage: { available: boolean; kind: string; platform: string };
}

const desktopStore = vi.hoisted(
  (): DesktopStoreMock => ({
    settings: {
      selected_provider: null,
      providers: {},
    },
    apiKeys: {},
    secretStorage: {
      available: true,
      kind: "local_file",
      platform: "darwin",
    },
  }),
);

vi.mock("@tauri-apps/api/core", () => ({
  invoke: (command: string, args?: Record<string, unknown>) => {
    if (command === "get_model_provider_settings") {
      return Promise.resolve(desktopStore.settings);
    }
    if (command === "get_model_provider_secret_storage_status") {
      return Promise.resolve(desktopStore.secretStorage);
    }
    if (command === "set_model_provider_settings") {
      const input = (args?.input ?? {}) as Record<string, unknown>;
      const provider = typeof input.provider === "string" ? input.provider : "";
      const apiKey =
        typeof input.apiKey === "string" && input.apiKey.trim() ? input.apiKey.trim() : null;
      if (input.clearApiKey) {
        delete desktopStore.apiKeys[provider];
      } else if (apiKey) {
        desktopStore.apiKeys[provider] = apiKey;
      }
      desktopStore.settings = {
        selected_provider: provider,
        providers: {
          ...desktopStore.settings.providers,
          [provider]: {
            model: input.model ?? null,
            endpoint: input.endpoint ?? null,
            thinking: input.thinking ?? null,
            reasoning_effort: input.reasoningEffort ?? null,
            purpose_models: input.purposeModels ?? null,
            api_key_configured: Boolean(desktopStore.apiKeys[provider]),
          },
        },
      };
      return Promise.resolve(desktopStore.settings);
    }
    if (command === "get_model_provider_api_key") {
      const provider = typeof args?.provider === "string" ? args.provider : "";
      return Promise.resolve(desktopStore.apiKeys[provider] ?? null);
    }
    return Promise.reject(new Error(`unexpected command: ${command}`));
  },
}));

import {
  configureProvider,
  providerDisplayName,
  getProviderSecretStorageStatus,
  getProviderOptions,
  isValidProviderEndpoint,
  listProviderModels,
  loadAndSyncModelProviderState,
  localProviderOptions,
  LOCAL_PROVIDER_GROUP,
  providerPickerEntries,
  saveAndApplyModelProviderConfig,
  testProviderConnection,
  normalizePurposeModels,
  PROVIDER_IDS,
} from "../modelProvider";
import type { ProviderOption, ProviderOptionsResponse } from "../modelProvider";

function providerOptionsBody(currentProvider = "lmstudio") {
  return {
    current_provider: currentProvider,
    providers: [
      {
        id: "lmstudio",
        label: "LM Studio",
        current: currentProvider === "lmstudio",
        model: null,
        endpoint: null,
        requires_api_key: false,
        supports_api_key: false,
        supports_endpoint: false,
        supports_thinking: false,
        api_key_configured: false,
      },
      {
        id: "deepseek",
        label: "DeepSeek",
        current: currentProvider === "deepseek",
        model: "deepseek-v4-flash",
        endpoint: "https://api.deepseek.com",
        requires_api_key: true,
        supports_api_key: true,
        supports_endpoint: true,
        supports_thinking: true,
        api_key_configured: true,
      },
    ],
  };
}

function parseJsonBody(init?: RequestInit): Record<string, unknown> {
  if (typeof init?.body !== "string") {
    throw new Error("expected JSON string request body");
  }

  return JSON.parse(init.body) as Record<string, unknown>;
}

describe("model provider API client", () => {
  beforeEach(() => {
    desktopStore.settings = { selected_provider: null, providers: {} };
    desktopStore.apiKeys = {};
    desktopStore.secretStorage = { available: true, kind: "local_file", platform: "darwin" };
  });

  afterEach(() => {
    vi.restoreAllMocks();
    vi.unstubAllGlobals();
  });

  it("validates optional provider endpoints as absolute http(s) URLs", () => {
    expect(isValidProviderEndpoint("")).toBe(true);
    expect(isValidProviderEndpoint("   ")).toBe(true);
    expect(isValidProviderEndpoint("https://api.deepseek.com")).toBe(true);
    expect(isValidProviderEndpoint("http://127.0.0.1:1234/v1")).toBe(true);

    expect(isValidProviderEndpoint("localhost:1234/v1")).toBe(false);
    expect(isValidProviderEndpoint("ftp://example.com/v1")).toBe(false);
    expect(isValidProviderEndpoint("not a url")).toBe(false);
  });

  it("normalizes unknown secret storage kinds to unsupported", async () => {
    desktopStore.secretStorage = {
      available: false,
      kind: "browser_memory",
      platform: "unknown",
    };

    await expect(getProviderSecretStorageStatus()).resolves.toEqual({
      available: false,
      kind: "unsupported",
      platform: "unknown",
    });
  });

  it("normalizes local file secret storage reported by the Tauri shell", async () => {
    await expect(getProviderSecretStorageStatus()).resolves.toEqual({
      available: true,
      kind: "local_file",
      platform: "darwin",
    });
  });

  it("normalizes provider options and filters duplicate provider ids", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: true,
        json: () =>
          Promise.resolve({
            current_provider: "deepseek",
            providers: [
              ...providerOptionsBody("deepseek").providers,
              {
                id: "deepseek",
                label: "Duplicate",
                current: false,
                model: "ignored",
                endpoint: null,
                requires_api_key: true,
                supports_api_key: true,
                supports_endpoint: true,
                supports_thinking: true,
                api_key_configured: false,
              },
              {
                id: "slice_verify",
                label: "Slice Verify",
                current: true,
                model: null,
                endpoint: null,
                requires_api_key: false,
                supports_api_key: false,
                supports_endpoint: false,
                supports_thinking: false,
                api_key_configured: false,
              },
            ],
          }),
      }),
    );

    await expect(getProviderOptions()).resolves.toMatchObject({
      current_provider: "deepseek",
      providers: [
        { id: "lmstudio", api_key_configured: false },
        { id: "deepseek", model: "deepseek-v4-flash", api_key_configured: true },
      ],
    });
  });

  it("keeps an unknown current provider as explicit unconfigured state, not a retired test provider", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: true,
        json: () =>
          Promise.resolve({
            current_provider: "removed_vendor",
            providers: [
              {
                id: "deepseek",
                label: "DeepSeek",
                current: false,
                model: null,
                endpoint: null,
                requires_api_key: true,
                supports_api_key: true,
                supports_endpoint: true,
                supports_thinking: true,
                api_key_configured: false,
              },
            ],
          }),
      }),
    );

    const options = await getProviderOptions();
    expect(options.current_provider).toBeNull();
    expect(options.providers.map((option) => option.id)).toEqual(["deepseek"]);
  });

  it("keeps an unknown provider in the models response as null, not a retired test provider", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: true,
        json: () => Promise.resolve({ ok: false, provider: "removed_vendor", models: [] }),
      }),
    );

    await expect(listProviderModels({ provider: "deepseek" })).resolves.toMatchObject({
      provider: null,
    });
  });

  it("loads runtime state without selecting a provider instead of defaulting to a provider", async () => {
    const bodies: Record<string, unknown>[] = [];

    vi.stubGlobal(
      "fetch",
      vi.fn((_input: RequestInfo | URL, init?: RequestInit) => {
        if (init?.method === "PUT") {
          bodies.push(parseJsonBody(init));
          return Promise.resolve({
            ok: true,
            json: () => Promise.resolve({ ok: true, provider: "deepseek" }),
          });
        }

        return Promise.resolve({
          ok: true,
          json: () => Promise.resolve({ current_provider: "removed_vendor", providers: [] }),
        });
      }),
    );

    const state = await loadAndSyncModelProviderState();

    expect(state.selectedProvider).toBeNull();
    // 没有已保存的选择时不得向后端伪造一次 provider 配置。
    expect(bodies).toEqual([]);
  });

  it("preserves the OpenAI-compatible vendor matrix from the backend registry", async () => {
    const matrix = [
      "openai",
      "openai_subscription",
      "minimax",
      "minimax_cn",
      "zhipu",
      "kimi",
      "gemini",
    ] as const;

    vi.stubGlobal(
      "fetch",
      vi.fn(() =>
        Promise.resolve({
          ok: true,
          json: () =>
            Promise.resolve({
              current_provider: "openai",
              providers: matrix.map((id) => ({
                id,
                label: id,
                current: id === "openai",
                model: null,
                endpoint: null,
                requires_api_key: true,
                supports_api_key: true,
                supports_endpoint: true,
                supports_thinking: false,
                api_key_configured: false,
              })),
            }),
        }),
      ),
    );

    const options = await getProviderOptions();
    expect(options.current_provider).toBe("openai");
    expect(options.providers.map((option) => option.id)).toEqual([...matrix]);
  });

  it("keeps the local strata provider from the backend registry", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: true,
        json: () =>
          Promise.resolve({
            current_provider: "strata",
            providers: [
              {
                id: "strata",
                label: "Strata",
                current: true,
                model: "iq3_s",
                endpoint: "http://127.0.0.1:47831/v1",
                requires_api_key: false,
                supports_api_key: true,
                supports_endpoint: false,
                supports_thinking: true,
                api_key_configured: false,
              },
            ],
          }),
      }),
    );

    await expect(getProviderOptions()).resolves.toMatchObject({
      current_provider: "strata",
      providers: [
        {
          id: "strata",
          label: "Strata",
          model: "iq3_s",
          endpoint: "http://127.0.0.1:47831/v1",
          requires_api_key: false,
          supports_api_key: true,
        },
      ],
    });
  });

  it("sends provider config to the backend using the runtime contract", async () => {
    const bodies: Record<string, unknown>[] = [];
    vi.stubGlobal(
      "fetch",
      vi.fn((_input: RequestInfo | URL, init?: RequestInit) => {
        bodies.push(parseJsonBody(init));
        return Promise.resolve({
          ok: true,
          json: () => Promise.resolve({ ok: true, provider: "deepseek", model: "deepseek-v4-pro" }),
        });
      }),
    );

    await configureProvider({
      provider: "deepseek",
      model: "deepseek-v4-pro",
      endpoint: "https://api.deepseek.com/v1",
      apiKey: "secret",
      clearApiKey: false,
      thinking: "enabled",
      reasoningEffort: "medium",
    });

    expect(bodies).toEqual([
      {
        provider: "deepseek",
        model: "deepseek-v4-pro",
        endpoint: "https://api.deepseek.com/v1",
        api_key: "secret",
        clear_api_key: false,
        thinking: "enabled",
        reasoning_effort: "medium",
        purpose_models: null,
      },
    ]);
  });

  it("sends whitelisted per-purpose model overrides and drops unknown or empty entries", async () => {
    const bodies: Record<string, unknown>[] = [];
    vi.stubGlobal(
      "fetch",
      vi.fn((_input: RequestInfo | URL, init?: RequestInit) => {
        bodies.push(parseJsonBody(init));
        return Promise.resolve({
          ok: true,
          json: () => Promise.resolve({ ok: true, provider: "lmstudio", model: "m-global" }),
        });
      }),
    );

    await configureProvider({
      provider: "lmstudio",
      model: "m-global",
      purposeModels: {
        writer: " m-writer ",
        planner: "",
        bogus: "m-x",
      },
    });

    expect(bodies[0].purpose_models).toEqual({ writer: "m-writer" });
  });

  it("normalizes stored purpose overrides against the route-key whitelist", () => {
    expect(normalizePurposeModels({ writer: "m-w", bogus: "x", evaluator: "  " })).toEqual({
      writer: "m-w",
    });
    expect(normalizePurposeModels(null)).toBeNull();
    expect(normalizePurposeModels({})).toBeNull();
  });

  it("tests provider config without requiring a save first", async () => {
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: () =>
        Promise.resolve({
          ok: false,
          connected: false,
          provider: "deepseek",
          model: "deepseek-v4-flash",
          message: "连接不可用",
        }),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(
      testProviderConnection({ provider: "deepseek", clearApiKey: true }),
    ).resolves.toMatchObject({ ok: false, connected: false });

    expect(parseJsonBody(fetchMock.mock.calls[0]?.[1] as RequestInit | undefined)).toMatchObject({
      provider: "deepseek",
      clear_api_key: true,
    });
  });

  it("re-reads the global provider health on a lifecycle refresh without polling or copying facts", async () => {
    const client = new QueryClient();
    const query = providerHealthQuery();
    const observer = new QueryObserver(client, query);
    const connected = { connected: true, provider_display_name: "本地模型" };
    const disconnected = { connected: false, provider_display_name: "本地模型" };
    const response = (value: object) => new Response(JSON.stringify(value), { status: 200 });
    const fetcher = vi
      .fn()
      .mockResolvedValueOnce(response(connected))
      .mockResolvedValueOnce(response(disconnected))
      .mockResolvedValueOnce(response(connected));
    vi.stubGlobal("fetch", fetcher);
    const unsubscribe = observer.subscribe(() => {});
    try {
      expect(fetcher).not.toHaveBeenCalled();
      await refreshProviderHealth(client);
      expect(observer.getCurrentResult().data).toEqual(connected);
      await refreshProviderHealth(client);
      expect(observer.getCurrentResult().data).toEqual(disconnected);
      await refreshProviderHealth(client);
      expect(observer.getCurrentResult().data).toEqual(connected);
      expect(fetcher).toHaveBeenCalledTimes(3);
    } finally {
      unsubscribe();
      client.clear();
    }
  });

  it("does not let an obsolete provider probe overwrite newer connection evidence", async () => {
    const client = new QueryClient();
    const query = providerHealthQuery();
    let deliverOld!: (response: Response) => void;
    const connected = { connected: true, provider_display_name: "本地模型" };
    const disconnected = { connected: false, provider_display_name: "本地模型" };
    const fetcher = vi
      .fn()
      .mockImplementationOnce(
        () =>
          new Promise<Response>((resolve) => {
            deliverOld = resolve;
          }),
      )
      .mockResolvedValueOnce(new Response(JSON.stringify(disconnected), { status: 200 }));
    vi.stubGlobal("fetch", fetcher);
    try {
      const first = refreshProviderHealth(client);
      await vi.waitFor(() => expect(fetcher).toHaveBeenCalledTimes(1));
      await refreshProviderHealth(client);
      const firstRequest = fetcher.mock.calls[0][1] as RequestInit;
      expect(firstRequest.signal?.aborted).toBe(true);
      expect(client.getQueryData(query.queryKey)).toEqual(disconnected);
      deliverOld(new Response(JSON.stringify(connected), { status: 200 }));
      await first;
      await Promise.resolve();
      expect(client.getQueryData(query.queryKey)).toEqual(disconnected);
    } finally {
      client.clear();
    }
  });

  it("loads live provider models through the backend contract", async () => {
    const fetchMock = vi.fn((_input: RequestInfo | URL, _init?: RequestInit) =>
      Promise.resolve({
        ok: true,
        json: () =>
          Promise.resolve({
            ok: true,
            provider: "deepseek",
            models: [
              { id: "deepseek-chat", label: "DeepSeek Chat", owned_by: "deepseek" },
              { id: "deepseek-chat", label: "duplicate", owned_by: "deepseek" },
              { id: "deepseek-reasoner", label: null, owned_by: "deepseek" },
            ],
          }),
      }),
    );
    vi.stubGlobal("fetch", fetchMock);

    await expect(
      listProviderModels({
        provider: "deepseek",
        endpoint: "https://api.deepseek.com",
        apiKey: "secret",
      }),
    ).resolves.toMatchObject({
      ok: true,
      provider: "deepseek",
      models: [
        { id: "deepseek-chat", label: "DeepSeek Chat", owned_by: "deepseek" },
        { id: "deepseek-reasoner", label: "deepseek-reasoner", owned_by: "deepseek" },
      ],
    });

    const requestUrl = fetchMock.mock.calls[0]?.[0];
    if (typeof requestUrl !== "string") throw new Error("expected request URL string");

    expect(requestUrl).toContain("/api/provider/models");
    expect(parseJsonBody(fetchMock.mock.calls[0]?.[1])).toMatchObject({
      provider: "deepseek",
      endpoint: "https://api.deepseek.com",
      api_key: "secret",
    });
  });

  it("stores non-secret preferences and clears saved desktop api keys", async () => {
    const bodies: Record<string, unknown>[] = [];

    vi.stubGlobal(
      "fetch",
      vi.fn((_input: RequestInfo | URL, init?: RequestInit) => {
        if (init?.method === "PUT") {
          bodies.push(parseJsonBody(init));
          return Promise.resolve({
            ok: true,
            json: () =>
              Promise.resolve({ ok: true, provider: "deepseek", model: "deepseek-v4-pro" }),
          });
        }

        return Promise.resolve({
          ok: true,
          json: () => Promise.resolve(providerOptionsBody("deepseek")),
        });
      }),
    );

    await saveAndApplyModelProviderConfig({
      provider: "deepseek",
      model: "deepseek-v4-pro",
      endpoint: "https://api.deepseek.com",
      apiKey: "secret",
      thinking: "enabled",
      reasoningEffort: "medium",
    });

    expect(desktopStore.settings.providers.deepseek?.api_key_configured).toBe(true);
    expect(JSON.stringify(desktopStore.settings)).not.toContain("secret");
    expect(bodies[0]).toMatchObject({ api_key: "secret", clear_api_key: false });

    await saveAndApplyModelProviderConfig({
      provider: "deepseek",
      model: "deepseek-v4-pro",
      endpoint: "https://api.deepseek.com",
      clearApiKey: true,
    });

    expect(desktopStore.settings.providers.deepseek?.api_key_configured).toBe(false);
    expect(bodies[1]).toMatchObject({ api_key: null, clear_api_key: true });
  });
});

describe("providerDisplayName", () => {
  it("uses author-visible display_name only, never internal label/model ids", () => {
    expect(
      providerDisplayName({
        display_name: "本地模型",
      }),
    ).toBe("本地模型");

    expect(providerDisplayName({})).toBe("当前模型服务");

    // 只有内部 label/model 时不得回退（作者面不展示 Stub / slice_verify）。
    expect(
      providerDisplayName({
        label: "Stub",
        model: "slice_verify",
      } as never),
    ).toBe("当前模型服务");
  });
});

describe("provider picker grouping", () => {
  function option(id: ProviderOption["id"], label: string, displayName?: string): ProviderOption {
    return {
      id,
      label,
      display_name: displayName,
      current: false,
      model: null,
      endpoint: null,
      requires_api_key: false,
      supports_api_key: false,
      supports_endpoint: false,
      supports_thinking: false,
      api_key_configured: false,
      context_window: null,
    };
  }

  // 与后端真实 registry 顺序一致：本地 provider 不连续，选择页不得并列同名项。
  const options: ProviderOptionsResponse = {
    current_provider: "deepseek",
    providers: [
      option("anthropic", "Anthropic", "Anthropic"),
      option("deepseek", "DeepSeek", "DeepSeek"),
      option("lmstudio", "LM Studio", "本地模型"),
      option("minimax", "Minimax (国际版)", "Minimax"),
      option("splash", "Splash", "本地模型"),
      option("strata", "Strata", "本地模型"),
      option("zhipu", "智谱", "智谱"),
    ],
  };

  it("folds every local backend into one 本地模型 entry", () => {
    const entries = providerPickerEntries(options);

    expect(entries.map((entry) => entry.value)).toEqual([
      "anthropic",
      "deepseek",
      LOCAL_PROVIDER_GROUP,
      "minimax",
      "zhipu",
    ]);
    expect(entries.filter((entry) => entry.value === LOCAL_PROVIDER_GROUP)).toHaveLength(1);
    expect(entries.find((entry) => entry.value === LOCAL_PROVIDER_GROUP)?.provider).toBeNull();
  });

  it("keeps every local backend selectable in the second level", () => {
    expect(localProviderOptions(options).map((provider) => provider.id)).toEqual([
      "lmstudio",
      "splash",
      "strata",
    ]);
  });

  it("adds no local group when the registry has no local backend", () => {
    const entries = providerPickerEntries({
      current_provider: "deepseek",
      providers: [option("deepseek", "DeepSeek", "DeepSeek")],
    });

    expect(entries.map((entry) => entry.value)).toEqual(["deepseek"]);
    expect(localProviderOptions({ current_provider: "deepseek", providers: [] })).toEqual([]);
  });
});

// B85: desktop saved facts never stand in for backend runtime facts.
describe("context window boundaries", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });
  it("keeps absent/malformed runtime facts unknown and accepts only real facts", async () => {
    const body = providerOptionsBody();
    Object.assign(body.providers[0], {
      context_window: {
        effective_tokens: 32000,
        default_tokens: 32000,
        source: "conservative_default",
      },
    });
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({ ok: true, json: () => Promise.resolve(body) }),
    );
    const result = await getProviderOptions();
    expect(result.providers[0].context_window).toEqual({
      effective_tokens: 32000,
      default_tokens: 32000,
      source: "conservative_default",
    });
    expect(result.providers[1].context_window).toBeNull();
    Object.assign(body.providers[0], {
      context_window: {
        effective_tokens: 4294967296,
        default_tokens: 32000,
        source: "runtime_override",
      },
    });
    expect((await getProviderOptions()).providers[0].context_window?.effective_tokens).toBe(
      4294967296,
    );
    Object.assign(body.providers[0], {
      context_window: { effective_tokens: 0, default_tokens: 32000, source: "runtime_override" },
    });
    expect((await getProviderOptions()).providers[0].context_window).toBeNull();
  });
});

describe("PROVIDER_IDS", () => {
  it("keeps the local splash provider selectable in backend-driven options", () => {
    // 本机 Splash 供应商由后端 Gateway registry 注册；前端白名单缺项时
    // normalizeProviderOptions 会把它当未知 id 静默丢弃，模型设置页就选不到它。
    expect(PROVIDER_IDS).toContain("splash");
  });
});
