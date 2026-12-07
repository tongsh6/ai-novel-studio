// Design: docs/design/ui/48-design-system-and-tokens.md §4
import type { ReactNode } from "react";
import styles from "./Badge.module.css";

export type BadgeTone = "neutral" | "tentative" | "accepted" | "warning" | "danger";

export function Badge({
  tone = "neutral",
  className,
  children,
}: {
  tone?: BadgeTone;
  className?: string;
  children: ReactNode;
}) {
  const classes = [styles.badge, styles[tone], className].filter(Boolean).join(" ");
  return (
    <span className={classes} data-tone={tone}>
      {children}
    </span>
  );
}

export type StatusDotTone = "ok" | "warn" | "danger" | "muted";

const DOT_TONE_CLASS: Record<StatusDotTone, string> = {
  ok: styles.dotOk,
  warn: styles.dotWarn,
  danger: styles.dotDanger,
  muted: styles.dotMuted,
};

export function StatusDot({
  tone = "muted",
  className,
}: {
  tone?: StatusDotTone;
  className?: string;
}) {
  const classes = [styles.dot, DOT_TONE_CLASS[tone], className].filter(Boolean).join(" ");
  return <span className={classes} data-tone={tone} aria-hidden="true" />;
}
