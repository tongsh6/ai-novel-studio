// Design: docs/design/ui/43-structure-panel.md §3
// Prototype: novel-studio.pen → 43§3-structure-panel (qJ5vQ)
import { useState } from "react";
import * as Tabs from "@radix-ui/react-tabs";
import { useQuery } from "@tanstack/react-query";
import { BookOpen, Users, X } from "lucide-react";
import type { Channel } from "phoenix";
import {
  getCharacters,
  getForeshadowing,
  getRules,
  getWorkProfile,
  getWorkStats,
  type CharacterData,
  type MemoryItemData,
} from "../lib/socket";
import type { AdoptionInboxEntry, AdoptionAction } from "../lib/schemas";
import { AdoptionCards } from "./UICards";
import { MarkdownText } from "./MarkdownText";
import { useAppStore } from "../lib/store";
import { workTocQuery } from "../lib/readingProjectionQuery";
import { workFactQuery, worksQuery } from "../lib/works";
import styles from "./StructurePanel.module.css";

export interface StructurePanelProps {
  channel: Channel | null;
  workId: string | null;
  pendingAdoptions: AdoptionInboxEntry[];
  adoptionReady: boolean;
  pendingActionKey: string | null;
  onClose?: () => void;
  onAdoption?: (action: AdoptionAction, editedContent?: string) => void;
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
  adoptionReady,
  pendingActionKey,
  onClose,
  onAdoption,
}: StructurePanelProps) {
  const [tab, setTab] = useState("toc");
  const { openReading } = useAppStore();
  const work = useQuery(worksQuery()).data?.find((item) => item.id === workId);
  const tocQuery = useQuery(workTocQuery(channel, workId));
  const profileQuery = useQuery(workFactQuery(channel, workId, "profile", getWorkProfile));
  const statsQuery = useQuery(workFactQuery(channel, workId, "stats", getWorkStats));
  const charactersQuery = useQuery(workFactQuery(channel, workId, "characters", getCharacters));
  const foreshadowingQuery = useQuery(
    workFactQuery(channel, workId, "foreshadowing", getForeshadowing),
  );
  const rulesQuery = useQuery(workFactQuery(channel, workId, "rules", getRules));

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
            人物
            {charactersQuery.data && !charactersQuery.isStale && !charactersQuery.isError
              ? ` (${charactersQuery.data.length})`
              : ""}
          </Tabs.Trigger>
          <Tabs.Trigger value="settings" className={styles.tabBtn}>
            设定与伏笔
          </Tabs.Trigger>
          <Tabs.Trigger value="overview" className={styles.tabBtn}>
            概览
          </Tabs.Trigger>
          <Tabs.Trigger value="pending" className={styles.tabBtn}>
            <span className={pendingAdoptions.length > 0 ? styles.tabTextAccent : undefined}>
              待采纳{adoptionReady ? ` (${pendingAdoptions.length})` : ""}
            </span>
          </Tabs.Trigger>
        </Tabs.List>

        <div className={styles.content}>
          <Tabs.Content value="toc" className={styles.tabContent}>
            {!tocQuery.data ||
            tocQuery.isError ||
            (tocQuery.data.volumes.length === 0 && (!channel || tocQuery.isStale)) ? (
              <div className={styles.cardDesc}>
                {tocQuery.isFetching ? "正在读取目录…" : "暂时无法读取目录。"}
              </div>
            ) : tocQuery.data.volumes.length > 0 ? (
              tocQuery.data.volumes.map((vol) => (
                <div key={vol.id} className={styles.section}>
                  <div className={styles.volumeHeader}>{vol.title}</div>
                  {vol.chapters.map((ch) => (
                    <button
                      key={ch.id}
                      type="button"
                      className={styles.cardItem}
                      onClick={() => openReading(ch.id)}
                    >
                      <div className={styles.cardTitle}>{ch.title}</div>
                      {ch.summary && <div className={styles.cardSummaryClamp}>{ch.summary}</div>}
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
                <div className={styles.emptyDesc}>
                  在对话中规划大纲或撰写正文并采纳后，将显示在这里。
                </div>
              </div>
            )}
          </Tabs.Content>

          <Tabs.Content value="characters" className={styles.tabContent}>
            {!charactersQuery.data ||
            charactersQuery.isError ||
            (charactersQuery.data.length === 0 && (!channel || charactersQuery.isStale)) ? (
              <div className={styles.cardDesc}>
                {charactersQuery.isFetching ? "正在读取人物档案…" : "暂时无法读取人物档案。"}
              </div>
            ) : charactersQuery.data.length > 0 ? (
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
                <div className={styles.emptyDesc}>
                  对话中提出人物设定并采纳后，会收录至人物档案。
                </div>
              </div>
            )}
          </Tabs.Content>

          <Tabs.Content value="settings" className={styles.tabContent}>
            <div className={styles.section}>
              <div className={styles.secHeader}>
                <span className={styles.secTitle}>伏笔与剧情事实</span>
              </div>
              {!foreshadowingQuery.data ||
              foreshadowingQuery.isError ||
              (foreshadowingQuery.data.length === 0 && (!channel || foreshadowingQuery.isStale)) ? (
                <div className={styles.cardDesc}>
                  {foreshadowingQuery.isFetching ? "正在读取伏笔…" : "暂时无法读取伏笔。"}
                </div>
              ) : foreshadowingQuery.data.length > 0 ? (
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
              {!rulesQuery.data ||
              rulesQuery.isError ||
              (rulesQuery.data.length === 0 && (!channel || rulesQuery.isStale)) ? (
                <div className={styles.cardDesc}>
                  {rulesQuery.isFetching ? "正在读取作品设定…" : "暂时无法读取作品设定。"}
                </div>
              ) : rulesQuery.data.length > 0 ? (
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
            {(!statsQuery.data || !profileQuery.data) && (
              <div className={styles.cardDesc}>暂未取得完整作品概况。</div>
            )}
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
                {work?.title && (
                  <div className={styles.profileRow}>
                    <dt>书名</dt>
                    <dd>{work.title}</dd>
                  </div>
                )}
                {work?.genre && (
                  <div className={styles.profileRow}>
                    <dt>题材</dt>
                    <dd>{work.genre}</dd>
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
                    <dd>
                      <MarkdownText text={profileQuery.data.theme} />
                    </dd>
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
            {!adoptionReady && (
              <div className={styles.cardDesc}>尚未确认最新待采纳内容，请查看当前讨论。</div>
            )}
            {pendingAdoptions.length > 0 ? (
              <AdoptionCards
                entries={pendingAdoptions}
                compact
                readOnly={!adoptionReady}
                pendingActionKey={pendingActionKey}
                onAction={onAdoption}
              />
            ) : adoptionReady ? (
              <div className={styles.emptySection}>
                <div className={styles.emptyTitle}>暂无待采纳候选</div>
              </div>
            ) : null}
          </Tabs.Content>
        </div>
      </Tabs.Root>
    </aside>
  );
}
