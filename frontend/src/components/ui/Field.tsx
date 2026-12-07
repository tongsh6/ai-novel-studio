// Design: docs/design/ui/48-design-system-and-tokens.md §4
import {
  forwardRef,
  type InputHTMLAttributes,
  type ReactNode,
  type SelectHTMLAttributes,
  type TextareaHTMLAttributes,
} from "react";
import styles from "./Field.module.css";

export function Field({
  label,
  htmlFor,
  hint,
  error,
  className,
  children,
}: {
  label: ReactNode;
  htmlFor?: string;
  hint?: ReactNode;
  error?: ReactNode;
  className?: string;
  children: ReactNode;
}) {
  return (
    <div className={className ? `${styles.field} ${className}` : styles.field}>
      {htmlFor ? (
        <label htmlFor={htmlFor} className={styles.label}>
          {label}
        </label>
      ) : (
        <span className={styles.label}>{label}</span>
      )}
      {children}
      {error ? (
        <p className={styles.error} role="alert">
          {error}
        </p>
      ) : hint ? (
        <p className={styles.hint}>{hint}</p>
      ) : null}
    </div>
  );
}

export interface InputProps extends InputHTMLAttributes<HTMLInputElement> {
  compact?: boolean;
  invalid?: boolean;
}

export const Input = forwardRef<HTMLInputElement, InputProps>(function Input(
  { compact = false, invalid = false, className, ...rest },
  ref,
) {
  const classes = [styles.control, compact ? styles.compact : undefined, className]
    .filter(Boolean)
    .join(" ");
  return (
    <input
      ref={ref}
      className={classes}
      data-invalid={invalid ? "true" : undefined}
      aria-invalid={invalid || undefined}
      {...rest}
    />
  );
});

export interface TextareaProps extends TextareaHTMLAttributes<HTMLTextAreaElement> {
  invalid?: boolean;
}

export const Textarea = forwardRef<HTMLTextAreaElement, TextareaProps>(function Textarea(
  { invalid = false, className, ...rest },
  ref,
) {
  const classes = [styles.control, styles.textarea, className].filter(Boolean).join(" ");
  return (
    <textarea
      ref={ref}
      className={classes}
      data-invalid={invalid ? "true" : undefined}
      aria-invalid={invalid || undefined}
      {...rest}
    />
  );
});

export interface SelectProps extends SelectHTMLAttributes<HTMLSelectElement> {
  compact?: boolean;
  invalid?: boolean;
}

export const Select = forwardRef<HTMLSelectElement, SelectProps>(function Select(
  { compact = false, invalid = false, className, children, ...rest },
  ref,
) {
  const classes = [styles.control, compact ? styles.compact : undefined, className]
    .filter(Boolean)
    .join(" ");
  return (
    <select
      ref={ref}
      className={classes}
      data-invalid={invalid ? "true" : undefined}
      aria-invalid={invalid || undefined}
      {...rest}
    >
      {children}
    </select>
  );
});
