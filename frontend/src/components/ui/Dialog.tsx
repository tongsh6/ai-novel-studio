// Design: docs/design/ui/48-design-system-and-tokens.md §4
import type { ReactNode } from "react";
import * as RadixDialog from "@radix-ui/react-dialog";
import styles from "./Dialog.module.css";

export interface DialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  size?: "sm" | "md";
  ariaLabel?: string;
  children: ReactNode;
}

export function Dialog({ open, onOpenChange, size = "sm", ariaLabel, children }: DialogProps) {
  return (
    <RadixDialog.Root open={open} onOpenChange={onOpenChange}>
      <RadixDialog.Portal>
        <RadixDialog.Overlay className={styles.overlay} />
        <RadixDialog.Content
          className={`${styles.content} ${styles[size]}`}
          aria-describedby={undefined}
          aria-label={ariaLabel}
        >
          {children}
        </RadixDialog.Content>
      </RadixDialog.Portal>
    </RadixDialog.Root>
  );
}

export function DialogHeader({ title, trailing }: { title: ReactNode; trailing?: ReactNode }) {
  return (
    <div className={styles.header}>
      <RadixDialog.Title className={styles.title}>{title}</RadixDialog.Title>
      {trailing}
    </div>
  );
}

export function DialogBody({ children, className }: { children: ReactNode; className?: string }) {
  return <div className={className ? `${styles.body} ${className}` : styles.body}>{children}</div>;
}

export function DialogDescription({ children }: { children: ReactNode }) {
  return <p className={styles.description}>{children}</p>;
}

export function DialogFooter({
  leading,
  status,
  children,
}: {
  leading?: ReactNode;
  status?: ReactNode;
  children: ReactNode;
}) {
  return (
    <div className={styles.footer}>
      {status}
      <div className={styles.footerRow}>
        {leading}
        <div className={styles.footerActions}>{children}</div>
      </div>
    </div>
  );
}
