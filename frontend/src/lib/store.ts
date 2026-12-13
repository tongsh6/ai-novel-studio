import { create } from "zustand";
import type { TextLocation } from "./people";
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
  readingLocation: TextLocation | null;
  openReading: (chapterId?: string | null, location?: TextLocation | null) => void;
  connection: JoinedWorkspace | null;
  setConnection: (connection: JoinedWorkspace | null) => void;
}

export const useAppStore = create<AppState>((set) => ({
  mode: "workbench",
  setMode: (mode) => set({ mode }),
  workId: null,
  selectWork: (workId) =>
    set((state) =>
      state.workId === workId ? state : { workId, readingChapterId: null, readingLocation: null },
    ),
  readingChapterId: null,
  readingLocation: null,
  openReading: (chapterId = null, readingLocation = null) =>
    set({ mode: "reading", readingChapterId: chapterId, readingLocation }),
  connection: null,
  setConnection: (connection) => set({ connection }),
}));
