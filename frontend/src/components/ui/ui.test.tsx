// Direct behavioral & accessibility checks for shared UI primitives (48 §4).
import type { KeyboardEvent } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { isImeComposing } from "../../lib/ime";
import { Badge, Banner, Button, EmptyState, Field, IconButton, Input } from "./index";

describe("UI primitives accessibility & state contracts", () => {
  it("Button disables interaction while loading and preserves visible text", () => {
    const html = renderToStaticMarkup(
      <Button variant="accent" loading>
        采纳
      </Button>,
    );
    expect(html).toContain("disabled");
    expect(html).toContain("采纳");
  });

  it("IconButton maps required label to aria-label and title", () => {
    const html = renderToStaticMarkup(
      <IconButton label="新建会话">
        <span>+</span>
      </IconButton>,
    );
    expect(html).toContain('aria-label="新建会话"');
    expect(html).toContain('title="新建会话"');
  });

  it("Banner uses role=alert for danger and role=status for warning/info", () => {
    const dangerHtml = renderToStaticMarkup(
      <Banner tone="danger" title="暂时无法读取正文">
        请重试。
      </Banner>,
    );
    const warnHtml = renderToStaticMarkup(
      <Banner tone="warning" title="尚未确认最新章节">
        当前阅读的内容可能不是最新版本。
      </Banner>,
    );
    expect(dangerHtml).toContain('role="alert"');
    expect(warnHtml).toContain('role="status"');
  });

  it("Field surfaces validation error with role=alert and marks Input aria-invalid", () => {
    const html = renderToStaticMarkup(
      <Field label="作品书名" htmlFor="work-title" error="请输入书名">
        <Input id="work-title" invalid />
      </Field>,
    );
    expect(html).toContain('for="work-title"');
    expect(html).toContain('role="alert"');
    expect(html).toContain('aria-invalid="true"');
  });

  it("Badge and EmptyState render semantic tone and guidance structure", () => {
    const badgeHtml = renderToStaticMarkup(<Badge tone="tentative">待采纳</Badge>);
    const emptyHtml = renderToStaticMarkup(
      <EmptyState title="暂无已采纳目录" description="在对话中规划大纲后显示在这里。" />,
    );
    expect(badgeHtml).toContain('data-tone="tentative"');
    expect(emptyHtml).toContain("暂无已采纳目录");
    expect(emptyHtml).toContain("在对话中规划大纲后显示在这里。");
  });

  it("isImeComposing guards native isComposing and keyCode 229", () => {
    const composing = {
      nativeEvent: { isComposing: true },
      keyCode: 13,
    } as unknown as KeyboardEvent<HTMLElement>;
    const key229 = {
      nativeEvent: { isComposing: false },
      keyCode: 229,
    } as unknown as KeyboardEvent<HTMLElement>;
    const plainEnter = {
      nativeEvent: { isComposing: false },
      keyCode: 13,
    } as unknown as KeyboardEvent<HTMLElement>;

    expect(isImeComposing(composing)).toBe(true);
    expect(isImeComposing(key229)).toBe(true);
    expect(isImeComposing(plainEnter)).toBe(false);
  });
});
