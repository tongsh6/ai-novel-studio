// Design: docs/design/ui/48-design-system-and-tokens.md §4
import type { ComponentPropsWithoutRef, ReactNode } from "react";
import * as RadixDropdown from "@radix-ui/react-dropdown-menu";
import styles from "./DropdownMenu.module.css";

export function DropdownMenu({
  open,
  onOpenChange,
  children,
}: {
  open?: boolean;
  onOpenChange?: (open: boolean) => void;
  children: ReactNode;
}) {
  return (
    <RadixDropdown.Root open={open} onOpenChange={onOpenChange}>
      {children}
    </RadixDropdown.Root>
  );
}

export function DropdownMenuTrigger({ children }: { children: ReactNode }) {
  return <RadixDropdown.Trigger asChild>{children}</RadixDropdown.Trigger>;
}

export function DropdownMenuContent({
  align = "start",
  sideOffset = 6,
  className,
  children,
}: {
  align?: "start" | "center" | "end";
  sideOffset?: number;
  className?: string;
  children: ReactNode;
}) {
  return (
    <RadixDropdown.Portal>
      <RadixDropdown.Content
        className={className ? `${styles.content} ${className}` : styles.content}
        align={align}
        sideOffset={sideOffset}
      >
        {children}
      </RadixDropdown.Content>
    </RadixDropdown.Portal>
  );
}

export interface DropdownMenuItemProps extends ComponentPropsWithoutRef<typeof RadixDropdown.Item> {
  active?: boolean;
  tone?: "default" | "accent" | "danger";
}

export function DropdownMenuItem({
  active = false,
  tone = "default",
  className,
  children,
  ...rest
}: DropdownMenuItemProps) {
  return (
    <RadixDropdown.Item
      className={className ? `${styles.item} ${className}` : styles.item}
      data-active={active ? "true" : undefined}
      data-tone={tone !== "default" ? tone : undefined}
      {...rest}
    >
      {children}
    </RadixDropdown.Item>
  );
}

export function DropdownMenuSeparator() {
  return <RadixDropdown.Separator className={styles.separator} />;
}
