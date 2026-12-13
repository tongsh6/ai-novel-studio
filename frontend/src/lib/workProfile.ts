// Design: docs/design/ui/43-structure-panel.md §4.1，docs/design/contracts/VS-04-adoption-boundary-contract-pack.md
import { PROFILE as copy } from "./copy";
import {
  ProfileKey as Key,
  type WorkProfile,
  type EditProfileAction,
  type ProfileChanges,
} from "./schemas";

type Value = string | number | null;
type FieldKind = "text" | "long" | "title" | "count";
export class ProfileField {
  readonly key: Key;
  readonly kind: FieldKind;

  constructor(key: Key, kind: FieldKind = "text") {
    this.key = key;
    this.kind = kind;
  }
  get label() {
    return copy.labels[this.key];
  }
  get hint() {
    return copy.hints[this.key];
  }
  read(book: WorkProfile) {
    return book[this.key];
  }
  get multiline() {
    return this.kind === "long";
  }
  get quantity() {
    return this.kind === "count";
  }
  parse(text: string): Value {
    if (!text.trim()) return null;
    if (this.quantity) return Number(text);
    return this.kind === "title" ? text.trim() : text;
  }
  error(text: string) {
    if (this.kind === "title") {
      const length = Array.from(text.trim()).length;
      if (length === 0 || length > 120) return copy.badTitle;
    }
    if (this.quantity && text.trim() && !validCount(text.trim())) return copy.badCount;
    return undefined;
  }
}

function validCount(text: string) {
  return /^[0-9]+$/.test(text) && Number.isSafeInteger(Number(text)) && Number(text) > 0;
}

const field = (key: Key) => new ProfileField(key);
const long = (key: Key) => new ProfileField(key, "long");
const count = (key: Key) => new ProfileField(key, "count");

export type ProfileSection = {
  heading: string;
  edit: string;
  withCover: boolean;
  fields: ProfileField[];
};

export const ProfileSections = {
  basic: {
    heading: copy.basic,
    edit: copy.editBasic,
    withCover: true,
    fields: [
      new ProfileField(Key.title, "title"),
      field(Key.pen_name),
      field(Key.genre),
      field(Key.tags),
      field(Key.tone_preference),
      field(Key.style_summary),
      field(Key.writing_status),
      field(Key.serial_form),
      field(Key.target_reader),
      long(Key.synopsis),
    ],
  },
  plan: {
    heading: copy.plan,
    edit: copy.editPlan,
    withCover: false,
    fields: [count(Key.target_length), count(Key.planned_volumes)],
  },
  direction: {
    heading: copy.direction,
    edit: copy.editDirection,
    withCover: false,
    fields: [long(Key.core_selling_point), long(Key.premise), long(Key.theme), long(Key.main_goal)],
  },
} satisfies Record<string, ProfileSection>;

type Entry = { field: ProfileField; before: Value; text: string };
type DraftState = {
  section: ProfileSection;
  action: EditProfileAction;
  entries: Entry[];
  originalCover: string | null;
  cover: string | null;
};

// 草稿只留正在编辑的一组原值。输入变化不直接改 Query 中的服务端事实。
export class ProfileDraft {
  private readonly state: DraftState;
  private constructor(state: DraftState) {
    this.state = state;
  }
  static begin(section: ProfileSection, book: WorkProfile, cover: string | null) {
    const entries = section.fields.map((field) => {
      const before = field.read(book);
      return { field, before, text: before === null ? "" : String(before) };
    });
    return new ProfileDraft({
      section,
      action: book.available_actions[0],
      entries,
      originalCover: cover,
      cover,
    });
  }
  get action() {
    return this.state.action;
  }
  get section() {
    return this.state.section;
  }
  get cover() {
    return this.state.cover;
  }
  get valid() {
    return this.state.entries.every(({ field, text }) => !field.error(text));
  }
  get changed() {
    return Object.keys(this.fields()).length > 0;
  }
  stale(book: WorkProfile) {
    return book.revision !== this.action.revision;
  }
  value(key: Key) {
    return this.state.entries.find((e) => e.field.key === key)!.text;
  }
  write(key: Key, text: string) {
    const entries = this.state.entries.map((e) => (e.field.key === key ? { ...e, text } : e));
    return new ProfileDraft({ ...this.state, entries });
  }
  withCover(cover: string | null) {
    return new ProfileDraft({ ...this.state, cover });
  }
  fields(): ProfileChanges {
    const changes = this.state.entries.flatMap(({ field, text, before }) => {
      const value = field.parse(text);
      return before === value ? [] : [[field.key, value] as const];
    });
    const result: ProfileChanges = Object.fromEntries(changes);
    if (this.section.withCover && this.cover !== this.state.originalCover)
      result.cover = this.cover;
    return result;
  }

  // 由作者确认换到新版。只带回亲自改过的部分，没改过的资料跟随新版。
  review(book: WorkProfile, cover: string | null) {
    let current = ProfileDraft.begin(this.section, book, cover);
    const changes = this.fields();
    for (const { field, text } of this.state.entries) {
      if (field.key in changes) current = current.write(field.key, text);
    }
    return "cover" in changes ? current.withCover(this.cover) : current;
  }
}
