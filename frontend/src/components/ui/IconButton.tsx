// Design: docs/design/ui/48-design-system-and-tokens.md §4
import type { ButtonHTMLAttributes, ReactNode } from "react";
import styles from "./IconButton.module.css";

export interface IconButtonProps extends Omit<
  ButtonHTMLAttributes<HTMLButtonElement>,
  "aria-label"
> {
  label: string;
  tone?: "ghost" | "subtle" | "danger";
  size?: "sm" | "md";
  children: ReactNode;
}

export function IconButton({
  label,
  tone = "ghost",
  size = "sm",
  title,
  className,
  type = "button",
  children,
  ...rest
}: IconButtonProps) {
  const classes = [styles.iconButton, styles[size], styles[tone], className]
    .filter(Boolean)
    .join(" ");

  return (
    <button type={type} className={classes} aria-label={label} title={title ?? label} {...rest}>
      {children}
    </button>
  );
}
