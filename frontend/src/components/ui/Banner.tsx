// Design: docs/design/ui/48-design-system-and-tokens.md §4
import type { ReactNode } from "react";
import { X } from "lucide-react";
import { IconButton } from "./IconButton";
import styles from "./Banner.module.css";

export type BannerTone = "info" | "warning" | "danger";

type BannerDismissProps =
  | { onDismiss?: (() => void) | undefined; dismissLabel: string }
  | { onDismiss?: undefined; dismissLabel?: undefined };

export function Banner({
  tone = "info",
  title,
  action,
  onDismiss,
  dismissLabel,
  fullWidth = false,
  className,
  children,
}: {
  tone?: BannerTone;
  title?: ReactNode;
  action?: ReactNode;
  fullWidth?: boolean;
  className?: string;
  children?: ReactNode;
} & BannerDismissProps) {
  const classes = [styles.banner, styles[tone], fullWidth ? styles.fullWidth : undefined, className]
    .filter(Boolean)
    .join(" ");

  return (
    <div className={classes} role={tone === "danger" ? "alert" : "status"}>
      <div className={styles.content}>
        {title ? <span className={styles.title}>{title}</span> : null}
        {children ? <span className={styles.body}>{children}</span> : null}
      </div>
      {(action || onDismiss) && (
        <div className={styles.actions}>
          {action}
          {onDismiss && dismissLabel ? (
            <IconButton label={dismissLabel} onClick={onDismiss}>
              <X size={13} aria-hidden="true" />
            </IconButton>
          ) : null}
        </div>
      )}
    </div>
  );
}
