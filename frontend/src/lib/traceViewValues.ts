// Shared parsing of the existing trace wire values; never infers runtime facts.
export type TraceSummaryLike = Record<string, unknown>;

export function objectValue(value: unknown): TraceSummaryLike | null {
  if (!value || typeof value !== "object" || Array.isArray(value)) return null;
  return value as TraceSummaryLike;
}

export function stringArray(value: unknown): string[] {
  if (!Array.isArray(value)) return [];

  return value.map((item) => stringValue(item)).filter((item): item is string => Boolean(item));
}

export function unique(values: string[]): string[] {
  return [...new Set(values)];
}

export function stringValue(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

export function booleanValue(value: unknown): boolean | null {
  if (typeof value === "boolean") return value;
  if (value === "true") return true;
  if (value === "false") return false;
  return null;
}
