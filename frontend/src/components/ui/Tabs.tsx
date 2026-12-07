// Design: docs/design/ui/48-design-system-and-tokens.md §4
import type { ReactNode } from "react";
import * as RadixTabs from "@radix-ui/react-tabs";
import styles from "./Tabs.module.css";

export function Tabs({
  value,
  onValueChange,
  className,
  children,
}: {
  value: string;
  onValueChange: (value: string) => void;
  className?: string;
  children: ReactNode;
}) {
  return (
    <RadixTabs.Root
      value={value}
      onValueChange={onValueChange}
      className={className ? `${styles.root} ${className}` : styles.root}
    >
      {children}
    </RadixTabs.Root>
  );
}

export function TabsList({ className, children }: { className?: string; children: ReactNode }) {
  return (
    <RadixTabs.List className={className ? `${styles.list} ${className}` : styles.list}>
      {children}
    </RadixTabs.List>
  );
}

export function TabsTrigger({
  value,
  accent = false,
  className,
  children,
}: {
  value: string;
  accent?: boolean;
  className?: string;
  children: ReactNode;
}) {
  return (
    <RadixTabs.Trigger
      value={value}
      className={className ? `${styles.trigger} ${className}` : styles.trigger}
      data-accent={accent ? "true" : undefined}
    >
      {children}
    </RadixTabs.Trigger>
  );
}

export function TabsContent({
  value,
  className,
  children,
}: {
  value: string;
  className?: string;
  children: ReactNode;
}) {
  return (
    <RadixTabs.Content
      value={value}
      className={className ? `${styles.content} ${className}` : styles.content}
    >
      {children}
    </RadixTabs.Content>
  );
}
