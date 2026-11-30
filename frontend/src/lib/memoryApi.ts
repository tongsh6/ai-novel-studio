import { apiBaseUrl } from "./env";

const BASE = apiBaseUrl;

export interface MemoryItem {
  id: string;
  work_id: string;
  volume_id?: string;
  arc_id?: string;
  chapter_id?: string;
  content: string;
  summary?: string | null;
  type: string;
  scope: string;
  status: string;
  source_type: string;
  source_id?: string;
  supersedes_ref?: string | null;
  superseded_by_ref?: string | null;
  reference_count: number;
  weight: number;
  confidence: number;
  source_confidence: number;
  locked: boolean;
  recallable: boolean;
  common_sense: boolean;
  valid_from?: NarrativePosition;
  valid_until?: NarrativePosition;
  expire_condition?: string;
  version: number;
  tags: string[];
  last_referenced_at?: string | null;
  created_at?: string | null;
  updated_at?: string | null;
}

export interface NarrativePosition {
  work_id: string;
  volume_id?: string;
  arc_id?: string;
  chapter_id?: string;
  scene_index?: number;
  narrative_layer?: string;
  timeline_node_id?: string;
}

export interface ApiResponse<T> {
  ok: boolean;
  data?: T;
  error?: string;
  count?: number;
}

export interface ReferenceLog {
  id: string;
  memory_id: string;
  work_id: string;
  task_id?: string;
  conversation_id?: string;
  reference_scene: string;
  reference_reason?: string;
  inserted_at: string;
}

export interface SearchParams {
  type?: string;
  scope?: string;
  status?: string;
  source_type?: string;
  locked?: boolean;
  recallable?: boolean;
  keyword?: string;
  sort_by?: string;
  sort_dir?: string;
  limit?: number;
  offset?: number;
}

async function request<T>(path: string, options: RequestInit = {}): Promise<ApiResponse<T>> {
  const res = await fetch(`${BASE}${path}`, {
    headers: { "Content-Type": "application/json", ...options.headers },
    ...options,
  });
  return res.json() as Promise<ApiResponse<T>>;
}

export async function listMemories(
  workId: string,
  params: SearchParams = {},
): Promise<ApiResponse<MemoryItem[]>> {
  const qs = new URLSearchParams();
  for (const [k, v] of Object.entries(params)) {
    if (v !== undefined && v !== null && v !== "") qs.set(k, String(v));
  }
  const query = qs.toString();
  return request<MemoryItem[]>(`/api/works/${workId}/memories${query ? `?${query}` : ""}`);
}

export async function getMemory(
  workId: string,
  memoryId: string,
): Promise<ApiResponse<MemoryItem>> {
  return request<MemoryItem>(`/api/works/${workId}/memories/${memoryId}`);
}

export async function lockMemory(
  workId: string,
  memoryId: string,
): Promise<ApiResponse<MemoryItem>> {
  return request<MemoryItem>(`/api/works/${workId}/memories/${memoryId}/lock`, { method: "POST" });
}

export async function unlockMemory(
  workId: string,
  memoryId: string,
): Promise<ApiResponse<MemoryItem>> {
  return request<MemoryItem>(`/api/works/${workId}/memories/${memoryId}/unlock`, {
    method: "POST",
  });
}

export async function deprecateMemory(
  workId: string,
  memoryId: string,
): Promise<ApiResponse<MemoryItem>> {
  return request<MemoryItem>(`/api/works/${workId}/memories/${memoryId}/deprecate`, {
    method: "POST",
  });
}

export async function archiveMemory(
  workId: string,
  memoryId: string,
): Promise<ApiResponse<MemoryItem>> {
  return request<MemoryItem>(`/api/works/${workId}/memories/${memoryId}/archive`, {
    method: "POST",
  });
}

export async function getMemoryReferences(
  workId: string,
  memoryId: string,
): Promise<ApiResponse<ReferenceLog[]>> {
  return request<ReferenceLog[]>(`/api/works/${workId}/memories/${memoryId}/references`);
}
