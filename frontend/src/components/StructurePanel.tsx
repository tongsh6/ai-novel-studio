// Design: docs/design/ui/43-structure-panel.md §3
// Prototype: novel-studio.pen → 43§3-structure-panel (qJ5vQ)
import { useState } from "react";
import * as Tabs from "@radix-ui/react-tabs";
import { useQuery } from "@tanstack/react-query";
import { BookOpen, Check, Users, X } from "lucide-react";
import type { Channel } from "phoenix";
import {
  getCharacters,
  getForeshadowing,
  getRules,
  getToc,
  getWorkProfile,
  getWorkStats,
  type CharacterData,
  type MemoryItemData,
} from "../lib/socket";
import type { ArtifactAdoptionEntry } from "../lib/schemas";
import { useAppStore } from "../lib/store";
import styles from "./StructurePanel.module.css";

export interface StructurePanelProps {
  channel: Channel | null;
  workId: string | null;
  pendingAdoptions: ArtifactAdoptionEntry[];
  onClose?: () => void;
  onAcceptArtifact?: (turnId: string, artifact: ArtifactAdoptionEntry) => void;
  onDiscardArtifact?: (turnId: string, artifact: ArtifactAdoptionEntry) => void;
}

const NARRATIVE_ROLE_LABELS: Record<string, string> = {
  PROTAGONIST: "主角",
  ANTAGONIST: "反派",
  SUPPORTING: "配角",
  MINOR: "次要",
  ENSEMBLE_POV: "群像视角",
};

export function StructurePanel({
  channel,
  workId,
  pendingAdoptions,
  onClose,
  onAcceptArtifact,
  onDiscardArtifact,
}: StructurePanelProps) {
  const [tab, setTab] = useState("toc");
  const { setMode, setContext } = useAppStore();
  const enabled = Boolean(channel && workId);

  const tocQuery = useQuery({
    queryKey: ["work-toc", workId],
    queryFn: () => getToc(channel!, workId!),
    enabled,
  });

  const profileQuery = useQuery({
    queryKey: ["work-profile", workId],
    queryFn: () => getWorkProfile(channel!, workId!),
    enabled,
  });

  const statsQuery = useQuery({
    queryKey: ["work-stats", workId],
    queryFn: () => getWorkStats(channel!, workId!),
    enabled,
  });

  const charactersQuery = useQuery({
    queryKey: ["work-characters", workId],
    queryFn: () => getCharacters(channel!, workId!),
    enabled,
  });

  const foreshadowingQuery = useQuery({
    queryKey: ["work-foreshadowing", workId],
    queryFn: () => getForeshadowing(channel!, workId!),
    enabled,
  });

  const rulesQuery = useQuery({
    queryKey: ["work-rules", workId],
    queryFn: () => getRules(channel!, workId!),
    enabled,
  });

  const openChapterInReadingMode = (chapterId: string, chapterTitle: string) => {
    setContext({ chapterId, chapterTitle });
    setMode("reading");
  };

  return (
    <aside className={styles.panel} aria-label="作品档案">
      <div className={styles.header}>
        <div className={styles.titleGroup}>
          <div className={styles.headerTitle}>作品档案</div>
          <div className={styles.headerSub}>仅展示作者已采纳的作品事实</div>
        </div>
        {onClose && (
          <button type="button" className={styles.closeBtn} onClick={onClose} aria-label="收起档案">
            <X size={16} />
          </button>
        )}
      </div>

      <Tabs.Root value={tab} onValueChange={setTab} className={styles.tabsRoot}>
        <Tabs.List className={styles.tabs}>
          <Tabs.Trigger value="toc" className={styles.tabBtn}>
            目录
          </Tabs.Trigger>
          <Tabs.Trigger value="characters" className={styles.tabBtn}>
            人物 ({charactersQuery.data?.length ?? 0})
          </Tabs.Trigger>
          <Tabs.Trigger value="settings" className={styles.tabBtn}>
            设定与伏笔
          </Tabs.Trigger>
          <Tabs.Trigger value="overview" className={styles.tabBtn}>
            概览
          </Tabs.Trigger>
          <Tabs.Trigger value="pending" className={styles.tabBtn}>
            <span className={pendingAdoptions.length > 0 ? styles.tabTextAccent : undefined}>
              待采纳 ({pendingAdoptions.length})
            </span>
          </Tabs.Trigger>
        </Tabs.List>

        <div className={styles.content}>
          <Tabs.Content value="toc" className={styles.tabContent}>
            {tocQuery.data && tocQuery.data.volumes.length > 0 ? (
              tocQuery.data.volumes.map((vol) => (
                <div key={vol.id} className={styles.section}>
                  <div className={styles.volumeHeader}>{vol.title}</div>
                  {vol.chapters.map((ch) => (
                    <button
                      key={ch.id}
                      type="button"
                      className={styles.cardItem}
                      onClick={() => openChapterInReadingMode(ch.id, ch.title)}
                    >
                      <div className={styles.cardTitle}>{ch.title}</div>
                      {ch.summary && <div className={styles.cardDesc}>{ch.summary}</div>}
                      <div className={styles.cardMeta}>
                        <span>{ch.word_count ? `${ch.word_count} 字` : "暂无已采纳正文"}</span>
                      </div>
                    </button>
                  ))}
                </div>
              ))
            ) : (
              <div className={styles.emptySection}>
                <BookOpen size={20} className={styles.emptyIcon} />
                <div className={styles.emptyTitle}>暂无已采纳目录</div>
                <div className={styles.emptyDesc}>在对话中规划大纲或撰写正文并采纳后，将显示在这里。</div>
              </div>
            )}
          </Tabs.Content>

          <Tabs.Content value="characters" className={styles.tabContent}>
            {charactersQuery.data && charactersQuery.data.length > 0 ? (
              charactersQuery.data.map((char: CharacterData) => (
                <div key={char.id} className={styles.cardNormal}>
                  <div className={styles.cardTitle}>
                    {char.name}
                    {char.narrative_role && (
                      <span className={styles.cardLabelInline}>
                        {" "}
                        · {NARRATIVE_ROLE_LABELS[char.narrative_role] ?? char.narrative_role}
                      </span>
                    )}
                  </div>
                  {char.role && <div className={styles.cardMeta}>{char.role}</div>}
                  {char.summary && <div className={styles.cardDesc}>{char.summary}</div>}
                </div>
              ))
            ) : (
              <div className={styles.emptySection}>
                <Users size={20} className={styles.emptyIcon} />
                <div className={styles.emptyTitle}>暂无已采纳人物</div>
                <div className={styles.emptyDesc}>对话中提出人物设定并采纳后，会收录至人物档案。</div>
              </div>
            )}
          </Tabs.Content>

          <Tabs.Content value="settings" className={styles.tabContent}>
            <div className={styles.section}>
              <div className={styles.secHeader}>
                <span className={styles.secTitle}>伏笔与剧情事实</span>
              </div>
              {foreshadowingQuery.data && foreshadowingQuery.data.length > 0 ? (
                foreshadowingQuery.data.map((item: MemoryItemData) => (
                  <div key={item.id} className={styles.cardNormal}>
                    {item.summary && <div className={styles.cardTitle}>{item.summary}</div>}
                    <div className={styles.cardDesc}>{item.content}</div>
                  </div>
                ))
              ) : (
                <div className={styles.cardDesc}>暂无已确认伏笔或剧情事实。</div>
              )}
            </div>

            <div className={styles.section}>
              <div className={styles.secHeader}>
                <span className={styles.secTitle}>世界观规则与风格约束</span>
              </div>
              {rulesQuery.data && rulesQuery.data.length > 0 ? (
                rulesQuery.data.map((item: MemoryItemData) => (
                  <div key={item.id} className={styles.cardNormal}>
                    {item.summary && <div className={styles.cardTitle}>{item.summary}</div>}
                    <div className={styles.cardDesc}>{item.content}</div>
                  </div>
                ))
              ) : (
                <div className={styles.cardDesc}>暂无已确认规则或风格约束。</div>
              )}
            </div>
          </Tabs.Content>

          <Tabs.Content value="overview" className={styles.tabContent}>
            {statsQuery.data && (
              <div className={styles.overview}>
                <div className={styles.overviewItem}>
                  <span className={styles.overviewLabel}>已采纳总字数</span>
                  <span className={styles.overviewValueAccent}>
                    {statsQuery.data.words_total.toLocaleString()}
                  </span>
                </div>
                <div className={styles.overviewItem}>
                  <span className={styles.overviewLabel}>章节数</span>
                  <span className={styles.overviewValue}>{statsQuery.data.chapters}</span>
                </div>
                <div className={styles.overviewItem}>
                  <span className={styles.overviewLabel}>人物数</span>
                  <span className={styles.overviewValue}>{statsQuery.data.characters}</span>
                </div>
                <div className={styles.overviewItem}>
                  <span className={styles.overviewLabel}>确认设定</span>
                  <span className={styles.overviewValue}>{statsQuery.data.memory_items}</span>
                </div>
              </div>
            )}

            {profileQuery.data && (
              <dl className={styles.profileRows}>
                {profileQuery.data.title && (
                  <div className={styles.profileRow}>
                    <dt>书名</dt>
                    <dd>{profileQuery.data.title}</dd>
                  </div>
                )}
                {profileQuery.data.genre && (
                  <div className={styles.profileRow}>
                    <dt>题材</dt>
                    <dd>{profileQuery.data.genre}</dd>
                  </div>
                )}
                {profileQuery.data.premise && (
                  <div className={styles.profileRow}>
                    <dt>前提</dt>
                    <dd>{profileQuery.data.premise}</dd>
                  </div>
                )}
                {profileQuery.data.theme && (
                  <div className={styles.profileRow}>
                    <dt>主题</dt>
                    <dd>{profileQuery.data.theme}</dd>
                  </div>
                )}
                {profileQuery.data.main_goal && (
                  <div className={styles.profileRow}>
                    <dt>主线目标</dt>
                    <dd>{profileQuery.data.main_goal}</dd>
                  </div>
                )}
                {profileQuery.data.tone_preference && (
                  <div className={styles.profileRow}>
                    <dt>基调</dt>
                    <dd>{profileQuery.data.tone_preference}</dd>
                  </div>
                )}
              </dl>
            )}
          </Tabs.Content>

          <Tabs.Content value="pending" className={styles.tabContent}>
            {pendingAdoptions.length > 0 ? (
              pendingAdoptions.map((entry) => (
                <div key={entry.artifact_id} className={styles.cardAccent}>
                  <div className={styles.cardTitle}>
                    {entry.title || entry.artifact_type}
                  </div>
                  <div className={styles.cardDesc}>
                    {String(
                      entry.payload?.body ??
                        entry.payload?.content ??
                        entry.payload?.summary ??
                        "待确认候选",
                    ).slice(0, 180)}
                  </div>
                  <div className={styles.cardActions}>
                    <button
                      type="button"
                      className={styles.btnPrimary}
                      onClick={() =>
                        onAcceptArtifact?.(entry.source_turn_ref ?? "", entry)
                      }
                    >
                      <Check size={14} /> 采纳
                    </button>
                    <button
                      type="button"
                      className={styles.btnGhost}
                      onClick={() =>
                        onDiscardArtifact?.(entry.source_turn_ref ?? "", entry)
                      }
                    >
                      舍弃
                    </button>
                  </div>
                </div>
              ))
            ) : (
              <div className={styles.emptySection}>
                <div className={styles.emptyTitle}>暂无待采纳候选</div>
                <div className={styles.emptyDesc}>所有提案均已处理完毕。</div>
              </div>
            )}
          </Tabs.Content>
        </div>
      </Tabs.Root>
    </aside>
  );
}
