import { create } from "zustand";
import type { Channel, Socket } from "phoenix";

export type WorkspaceMode = "workbench" | "reading";

interface JoinedWorkspace {
  workId: string;
  sessionId: string;
  channel: Channel;
  socket: Socket;
}

interface AppState {
  mode: WorkspaceMode;
  setMode: (mode: WorkspaceMode) => void;
  workId: string | null;
  selectWork: (workId: string | null) => void;
  readingChapterId: string | null;
  openReading: (chapterId?: string | null) => void;
  connection: JoinedWorkspace | null;
  setConnection: (connection: JoinedWorkspace | null) => void;
}

export const useAppStore = create<AppState>((set) => ({
  mode: "workbench",
  setMode: (mode) => set({ mode }),
  workId: null,
  selectWork: (workId) =>
    set((state) => (state.workId === workId ? state : { workId, readingChapterId: null })),
  readingChapterId: null,
  openReading: (chapterId = null) => set({ mode: "reading", readingChapterId: chapterId }),
  connection: null,
  setConnection: (connection) => set({ connection }),
}));
