// Regression for VS-09 work-management slice §6 frontend pure helper.
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

const workPrefState = vi.hoisted(() => ({
  lastOpened: null as string | null,
  fail: false,
  invokeCalls: [] as Array<{ command: string; args?: Record<string, unknown> }>,
}));

vi.mock("@tauri-apps/api/core", () => ({
  invoke: vi.fn((command: string, args?: Record<string, unknown>) => {
    workPrefState.invokeCalls.push({ command, args });
    if (workPrefState.fail) return Promise.reject(new Error("unavailable"));
    if (command === "get_last_opened_work_id") return Promise.resolve(workPrefState.lastOpened);
    if (command === "set_last_opened_work_id") {
      workPrefState.lastOpened = typeof args?.id === "string" ? args.id : null;
      return Promise.resolve();
    }
    return Promise.reject(new Error(`unexpected command: ${command}`));
  }),
}));

import {
  discardWork,
  duplicateWorkTitleIndex,
  ensureInitialWork,
  getLastOpenedWorkId,
  isCurrentWorkConnection,
  isValidWorkTitle,
  normalizeWorkTitle,
  pickInitialWorkId,
  renameWork,
  setLastOpenedWorkId,
  shouldPersistLastOpenedWorkId,
  type WorkDto,
} from "../works";

const work = (id: string): WorkDto => ({
  id,
  title: id,
  genre: null,
  status: "TENTATIVE",
  revision: 1,
  updated_at: null,
  inserted_at: null,
});

describe("pickInitialWorkId", () => {
  it("returns null when there are no works", () => {
    expect(pickInitialWorkId([], "anything")).toBeNull();
    expect(pickInitialWorkId([], null)).toBeNull();
  });

  it("returns lastOpened when it still exists", () => {
    const works = [work("a"), work("b"), work("c")];
    expect(pickInitialWorkId(works, "b")).toBe("b");
  });

  it("falls back to newest (works[0]) when lastOpened is missing", () => {
    const works = [work("newest"), work("middle"), work("oldest")];
    expect(pickInitialWorkId(works, null)).toBe("newest");
    expect(pickInitialWorkId(works, "deleted-id")).toBe("newest");
  });
});

describe("last opened work preference", () => {
  beforeEach(() => {
    workPrefState.lastOpened = null;
    workPrefState.fail = false;
    workPrefState.invokeCalls = [];
  });

  afterEach(() => {
    vi.restoreAllMocks();
  });

  it("persists and reads lastOpenedWorkId through the desktop preference command", async () => {
    await setLastOpenedWorkId("work-42");

    expect(await getLastOpenedWorkId()).toBe("work-42");
    expect(workPrefState.invokeCalls[0]).toEqual({
      command: "set_last_opened_work_id",
      args: { id: "work-42" },
    });
  });

  it("does not persist fallback workspace ids", async () => {
    await setLastOpenedWorkId("lobby");

    expect(workPrefState.invokeCalls).toEqual([]);
  });

  it("falls back to null when desktop preference IPC fails", async () => {
    workPrefState.fail = true;
    expect(await getLastOpenedWorkId()).toBeNull();
    await expect(setLastOpenedWorkId("work-42")).resolves.toBeUndefined();
  });
});

describe("work connection identity", () => {
  it("accepts only events from the active work connection", () => {
    expect(
      isCurrentWorkConnection({ token: 2, workId: "work-b" }, { token: 2, workId: "work-b" }),
    ).toBe(true);

    expect(
      isCurrentWorkConnection({ token: 2, workId: "work-b" }, { token: 1, workId: "work-a" }),
    ).toBe(false);

    expect(
      isCurrentWorkConnection({ token: 2, workId: "work-b" }, { token: 2, workId: "work-a" }),
    ).toBe(false);
  });

  it("persists only real work ids", () => {
    expect(shouldPersistLastOpenedWorkId("work-1")).toBe(true);
    expect(shouldPersistLastOpenedWorkId("lobby")).toBe(false);
    expect(shouldPersistLastOpenedWorkId("")).toBe(false);
    expect(shouldPersistLastOpenedWorkId(null)).toBe(false);
  });
});

describe("work lifecycle API", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("renames a work through PATCH /api/works/:id", async () => {
    const renamed = { work: { ...work("work/1"), title: "灵源纪元", revision: 2 } };
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: vi.fn().mockResolvedValue(renamed),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(renameWork("work/1", { title: "灵源纪元", revision: 1 })).resolves.toEqual(
      renamed.work,
    );

    expect(fetchMock).toHaveBeenCalledWith(expect.stringContaining("/api/works/work%2F1"), {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ title: "灵源纪元", revision: 1 }),
    });
  });

  it("ensures the startup work through the idempotent endpoint", async () => {
    const ensured = { work: { ...work("work-start"), title: "未命名作品" } };
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: vi.fn().mockResolvedValue(ensured),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(ensureInitialWork({ title: "未命名作品" })).resolves.toEqual(ensured.work);

    expect(fetchMock).toHaveBeenCalledWith(expect.stringContaining("/api/works/ensure-initial"), {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ title: "未命名作品" }),
    });
  });

  it("safely discards a work through POST /api/works/:id/discard", async () => {
    const discarded = { work: { ...work("work-1"), status: "DISCARDED", revision: 2 } };
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: vi.fn().mockResolvedValue(discarded),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(discardWork("work-1", { revision: 1 })).resolves.toEqual(discarded.work);

    expect(fetchMock).toHaveBeenCalledWith(expect.stringContaining("/api/works/work-1/discard"), {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ revision: 1 }),
    });
  });
});

describe("work title helpers", () => {
  it("normalizes and validates work titles", () => {
    expect(normalizeWorkTitle("  灵源纪元  ")).toBe("灵源纪元");
    expect(isValidWorkTitle("灵源纪元")).toBe(true);
    expect(isValidWorkTitle("   ")).toBe(false);
    expect(isValidWorkTitle("x".repeat(121))).toBe(false);
  });

  it("numbers duplicate work titles without exposing internal ids", () => {
    const works = [
      { ...work("work-a"), title: "未命名作品" },
      { ...work("work-b"), title: "灵源纪元" },
      { ...work("work-c"), title: " 未命名作品 " },
    ];

    expect(duplicateWorkTitleIndex(works[0], works)).toBe(1);
    expect(duplicateWorkTitleIndex(works[1], works)).toBeNull();
    expect(duplicateWorkTitleIndex(works[2], works)).toBe(2);
  });
});
