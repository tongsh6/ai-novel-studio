import { create } from "zustand";
import type { Channel } from "phoenix";

export type WorkspaceMode = "workbench" | "reading";

export interface SystemContext {
  workId: string | null;
  workTitle: string | null;
  assistantDisplayName: string | null;
  volumeId: string | null;
  volumeTitle: string | null;
  chapterId: string | null;
  chapterTitle: string | null;
}

export interface LongRunState {
  status: "idle" | "running" | "checkpoint" | "completed" | "failed";
  budgetUsed: number;
  budgetTotal: number;
  checkpointReason: string | null;
}

interface AppState {
  // Navigation & Mode
  mode: WorkspaceMode;
  setMode: (mode: WorkspaceMode) => void;

  // Context (Work, Volume, Chapter)
  context: SystemContext;
  setContext: (ctx: Partial<SystemContext>) => void;

  // Long-run Execution & Budget (export_work task_state)
  longRun: LongRunState;
  setLongRun: (state: Partial<LongRunState>) => void;

  // Channel reference (set by WorkspaceChat on connect)
  channel: Channel | null;
  setChannel: (ch: Channel | null) => void;

  // Connection
  socketConnected: boolean;
  setSocketConnected: (connected: boolean) => void;
}

export const useAppStore = create<AppState>((set) => ({
  mode: "workbench",
  setMode: (mode) => set({ mode }),

  context: {
    workId: null,
    workTitle: null,
    assistantDisplayName: null,
    volumeId: null,
    volumeTitle: null,
    chapterId: null,
    chapterTitle: null,
  },
  setContext: (ctx) => set((state) => ({ context: { ...state.context, ...ctx } })),

  longRun: {
    status: "idle",
    budgetUsed: 0,
    budgetTotal: 100,
    checkpointReason: null,
  },
  setLongRun: (stateUpdate) => set((state) => ({ longRun: { ...state.longRun, ...stateUpdate } })),

  channel: null,
  setChannel: (ch) => set({ channel: ch }),

  socketConnected: false,
  setSocketConnected: (connected) => set({ socketConnected: connected }),
}));
