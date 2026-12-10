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
  writes: Record<string, unknown>[];
  writeFailure: boolean;
}

const desktopStore = vi.hoisted(
  (): DesktopStoreMock => ({
    settings: {
      selected_provider: null,
      providers: {},
    },
    apiKeys: {},
    writes: [],
    writeFailure: false,
  }),
);

vi.mock("@tauri-apps/api/core", () => ({
  invoke: (command: string, args?: Record<string, unknown>) => {
    if (command === "get_model_provider_settings") {
      return Promise.resolve(desktopStore.settings);
    }
    if (command === "get_model_provider_api_key") {
      const provider = typeof args?.provider === "string" ? args.provider : "";
      return Promise.resolve(desktopStore.apiKeys[provider] ?? null);
    }
    if (command === "set_model_provider_settings") {
      desktopStore.writes.push(args ?? {});
      return desktopStore.writeFailure
        ? Promise.reject(new Error("readonly fixture"))
        : Promise.resolve();
    }
    return Promise.reject(new Error(`unexpected command: ${command}`));
  },
}));

import {
  configureProvider,
  getProviderOptions,
  getProviderSettingsOptions,
  saveModelProviderSettings,
  listProviderModels,
  restoreModelProviderPreferences,
  localProviderOptions,
  LOCAL_PROVIDER_GROUP,
  providerPickerEntries,
  testProviderConnection,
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
    desktopStore.writes = [];
    desktopStore.writeFailure = false;
  });

  afterEach(() => {
    vi.restoreAllMocks();
    vi.unstubAllGlobals();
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

  it("uses saved non-current choices and keys for the selected provider without writing", async () => {
    desktopStore.settings = {
      selected_provider: "lmstudio",
      providers: {
        deepseek: {
          model: "saved-model",
          endpoint: "https://example.invalid",
          api_key_configured: true,
        },
      },
    };
    desktopStore.apiKeys.deepseek = "synthetic-saved-key";
    const bodies: Record<string, unknown>[] = [];
    vi.stubGlobal(
      "fetch",
      vi.fn((_input: RequestInfo | URL, init?: RequestInit) => {
        if (init?.method === "POST") {
          bodies.push(parseJsonBody(init));
          return Promise.resolve({
            ok: true,
            json: () => Promise.resolve({ ok: true, provider: "deepseek", models: [] }),
          });
        }
        return Promise.resolve({ ok: true, json: () => Promise.resolve(providerOptionsBody()) });
      }),
    );
    const options = await getProviderSettingsOptions();
    expect(options.current_provider).toBe("lmstudio");
    expect(options.providers.find((p) => p.id === "deepseek")).toMatchObject({
      model: "saved-model",
      endpoint: "https://example.invalid",
      current: false,
      api_key_configured: true,
    });
    await listProviderModels({ provider: "deepseek", endpoint: "https://example.invalid" });
    await testProviderConnection({ provider: "deepseek", endpoint: "https://example.invalid" });
    expect(bodies).toHaveLength(2);
    expect(bodies.every((body) => body.api_key === "synthetic-saved-key")).toBe(true);
    expect(desktopStore.writes).toHaveLength(0);
  });

  it("persists actual applied fields only after runtime admission, preserving hidden settings and blank key", async () => {
    desktopStore.settings = {
      selected_provider: "lmstudio",
      providers: {
        deepseek: {
          thinking: "enabled",
          reasoning_effort: "high",
          purpose_models: { writer: "writer-model" },
        },
      },
    };
    desktopStore.apiKeys.deepseek = "synthetic-key";
    const events: string[] = [];
    vi.stubGlobal(
      "fetch",
      vi.fn((_input: RequestInfo | URL, init?: RequestInit) => {
        expect(desktopStore.writes).toHaveLength(0);
        if (init?.method === "PUT") {
          events.push("apply");
          expect(parseJsonBody(init)).toMatchObject({
            provider: "deepseek",
            model: "requested",
            api_key: "synthetic-key",
            thinking: "enabled",
            reasoning_effort: "high",
            purpose_models: { writer: "writer-model" },
          });
          return Promise.resolve({
            ok: true,
            json: () => Promise.resolve({ ok: true, provider: "deepseek" }),
          });
        }
        events.push("read-applied");
        const body = providerOptionsBody("deepseek");
        const selected = body.providers.find((p) => p.id === "deepseek")!;
        selected.model = "actual-model";
        return Promise.resolve({ ok: true, json: () => Promise.resolve(body) });
      }),
    );
    await saveModelProviderSettings({ provider: "deepseek", model: "requested" });
    expect(events).toEqual(["apply", "read-applied"]);
    expect(desktopStore.writes).toEqual([
      {
        input: {
          provider: "deepseek",
          model: "actual-model",
          endpoint: "https://api.deepseek.com",
          apiKey: null,
          clearApiKey: false,
        },
      },
    ]);
  });

  it("never persists rejected runtime configuration and reports partial save failure honestly", async () => {
    const rejected = vi
      .fn()
      .mockResolvedValue({
        ok: false,
        status: 422,
        json: () => Promise.resolve({ ok: false, message: "非法端点" }),
      });
    vi.stubGlobal("fetch", rejected);
    await expect(
      saveModelProviderSettings({ provider: "deepseek", endpoint: "invalid" }),
    ).rejects.toThrow("非法端点");
    expect(desktopStore.writes).toHaveLength(0);
    desktopStore.writeFailure = true;
    vi.stubGlobal(
      "fetch",
      vi.fn((_input: RequestInfo | URL, init?: RequestInit) =>
        Promise.resolve({
          ok: true,
          json: () =>
            Promise.resolve(
              init?.method === "PUT"
                ? { ok: true, provider: "deepseek" }
                : providerOptionsBody("deepseek"),
            ),
        }),
      ),
    );
    await expect(
      saveModelProviderSettings({ provider: "deepseek", apiKey: "synthetic-new" }),
    ).rejects.toThrow("当前运行配置已应用，但未能确认本地保存完成");
    expect(desktopStore.writes).toHaveLength(1);
    expect(desktopStore.writes[0]).toMatchObject({ input: { apiKey: "synthetic-new" } });
  });

  it("leaves the runtime unchanged when no provider preference was saved", async () => {
    const fetcher = vi.fn();
    vi.stubGlobal("fetch", fetcher);

    await restoreModelProviderPreferences();

    expect(fetcher).not.toHaveBeenCalled();
  });

  it("restores an actual stored provider selection and key into the runtime on startup", async () => {
    desktopStore.settings = {
      selected_provider: "deepseek",
      providers: {
        deepseek: {
          model: "deepseek-v4-pro",
          endpoint: "https://api.deepseek.com",
          thinking: "enabled",
          purpose_models: { writer: " m-writer ", bogus: "x", evaluator: "  " },
          api_key_configured: true,
        },
      },
    };
    desktopStore.apiKeys.deepseek = "fixture-key";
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
          json: () => Promise.resolve(providerOptionsBody(bodies.length ? "deepseek" : "lmstudio")),
        });
      }),
    );

    await restoreModelProviderPreferences();

    expect(bodies).toEqual([
      expect.objectContaining({
        provider: "deepseek",
        model: "deepseek-v4-pro",
        endpoint: "https://api.deepseek.com",
        api_key: "fixture-key",
        thinking: "enabled",
        purpose_models: { writer: "m-writer" },
      }),
    ]);
  });

  it("keeps actual backend provider choices and local runtime metadata", async () => {
    const ids = [
      "openai",
      "openai_subscription",
      "minimax",
      "minimax_cn",
      "zhipu",
      "kimi",
      "gemini",
      "splash",
      "strata",
    ];
    const providers = ids.map((id) => ({
      id,
      label: id === "strata" ? "Strata" : id,
      current: id === "strata",
      model: id === "strata" ? "iq3_s" : null,
      endpoint: id === "strata" ? "http://127.0.0.1:47831/v1" : null,
      requires_api_key: id !== "strata" && id !== "splash",
      supports_api_key: id !== "splash",
      supports_endpoint: id !== "strata" && id !== "splash",
      supports_thinking: id === "strata",
      api_key_configured: false,
    }));
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: true,
        json: () => Promise.resolve({ current_provider: "strata", providers }),
      }),
    );

    const options = await getProviderOptions();
    expect(options.current_provider).toBe("strata");
    expect(options.providers.map((option) => option.id)).toEqual(ids);
    expect(options.providers.find((option) => option.id === "strata")).toMatchObject({
      label: "Strata",
      model: "iq3_s",
      endpoint: "http://127.0.0.1:47831/v1",
      requires_api_key: false,
      supports_api_key: true,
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
