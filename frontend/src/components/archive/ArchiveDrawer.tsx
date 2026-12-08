// Design: docs/design/ui/43-structure-panel.md §3, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 43§5-structure-panel-expanded (ATnmR)
import { useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { BookOpen, Users } from "lucide-react";
import type { Channel } from "phoenix";
import {
  getCharacters,
  getForeshadowing,
  getRules,
  getWorkProfile,
  getWorkStats,
  type CharacterData,
  type MemoryItemData,
} from "../../lib/socket";
import type { AdoptionAction, AdoptionEdit, AdoptionInboxEntry } from "../../lib/schemas";
import { ARCHIVE } from "../../lib/copy";
import { useAppStore } from "../../lib/store";
import { workTocQuery } from "../../lib/readingProjectionQuery";
import { workFactQuery, worksQuery } from "../../lib/works";
import { AdoptionCards } from "../shared/AdoptionCards";
import { MarkdownText } from "../shared/MarkdownText";
import { EmptyState, Tabs, TabsContent, TabsList, TabsTrigger } from "../ui";
import styles from "./ArchiveDrawer.module.css";

export interface ArchiveDrawerProps {
  channel: Channel | null;
  workId: string | null;
  pendingAdoptions: AdoptionInboxEntry[];
  adoptionReady: boolean;
  pendingActionKey: string | null;
  onAdoption?: (action: AdoptionAction, editedContent?: AdoptionEdit) => void;
}

export function ArchiveDrawer({
  channel,
  workId,
  pendingAdoptions,
  adoptionReady,
  pendingActionKey,
  onAdoption,
}: ArchiveDrawerProps) {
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
    <aside className={styles.panel} aria-label={ARCHIVE.panelLabel}>
      <Tabs value={tab} onValueChange={setTab}>
        <TabsList>
          <TabsTrigger value="overview">{ARCHIVE.tabOverview}</TabsTrigger>
          <TabsTrigger value="toc">{ARCHIVE.tabToc}</TabsTrigger>
          <TabsTrigger value="characters">
            {ARCHIVE.tabCharacters}
            {charactersQuery.data && !charactersQuery.isStale && !charactersQuery.isError
              ? ` (${charactersQuery.data.length})`
              : ""}
          </TabsTrigger>
          <TabsTrigger value="settings">{ARCHIVE.tabSettings}</TabsTrigger>
          <TabsTrigger value="pending" accent={pendingAdoptions.length > 0}>
            {ARCHIVE.tabPending}
            {adoptionReady ? ` (${pendingAdoptions.length})` : ""}
          </TabsTrigger>
        </TabsList>

        <div className={styles.content}>
          <TabsContent value="toc">
            {!tocQuery.data ||
            tocQuery.isError ||
            (tocQuery.data.volumes.length === 0 && (!channel || tocQuery.isStale)) ? (
              <div className={styles.cardDesc}>
                {tocQuery.isFetching ? ARCHIVE.tocLoading : ARCHIVE.tocUnavailable}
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
                        <span>
                          {ch.word_count
                            ? ARCHIVE.tocWordsSuffix(ch.word_count)
                            : ARCHIVE.tocNoAcceptedProse}
                        </span>
                      </div>
                    </button>
                  ))}
                </div>
              ))
            ) : (
              <EmptyState
                compact
                icon={<BookOpen size={20} />}
                title={ARCHIVE.tocEmptyTitle}
                description={ARCHIVE.tocEmptyDesc}
              />
            )}
          </TabsContent>

          <TabsContent value="characters">
            {!charactersQuery.data ||
            charactersQuery.isError ||
            (charactersQuery.data.length === 0 && (!channel || charactersQuery.isStale)) ? (
              <div className={styles.cardDesc}>
                {charactersQuery.isFetching
                  ? ARCHIVE.charactersLoading
                  : ARCHIVE.charactersUnavailable}
              </div>
            ) : charactersQuery.data.length > 0 ? (
              charactersQuery.data.map((char: CharacterData) => (
                <div key={char.id} className={styles.cardNormal}>
                  <div className={styles.cardTitle}>
                    {char.name}
                    {char.narrative_role && (
                      <span className={styles.cardLabelInline}>
                        {" · "}
                        {ARCHIVE.narrativeRoleLabels[char.narrative_role] ?? char.narrative_role}
                      </span>
                    )}
                  </div>
                  {char.role && <div className={styles.cardMeta}>{char.role}</div>}
                  {char.summary && <div className={styles.cardDesc}>{char.summary}</div>}
                </div>
              ))
            ) : (
              <EmptyState
                compact
                icon={<Users size={20} />}
                title={ARCHIVE.charactersEmptyTitle}
                description={ARCHIVE.charactersEmptyDesc}
              />
            )}
          </TabsContent>

          <TabsContent value="settings">
            <div className={styles.section}>
              <div className={styles.secHeader}>
                <span className={styles.secTitle}>{ARCHIVE.foreshadowingHeading}</span>
              </div>
              {!foreshadowingQuery.data ||
              foreshadowingQuery.isError ||
              (foreshadowingQuery.data.length === 0 && (!channel || foreshadowingQuery.isStale)) ? (
                <div className={styles.cardDesc}>
                  {foreshadowingQuery.isFetching
                    ? ARCHIVE.foreshadowingLoading
                    : ARCHIVE.foreshadowingUnavailable}
                </div>
              ) : foreshadowingQuery.data.length > 0 ? (
                foreshadowingQuery.data.map((item: MemoryItemData) => (
                  <div key={item.id} className={styles.cardNormal}>
                    {item.summary && <div className={styles.cardTitle}>{item.summary}</div>}
                    <div className={styles.cardDesc}>{item.content}</div>
                  </div>
                ))
              ) : (
                <div className={styles.cardDesc}>{ARCHIVE.foreshadowingEmpty}</div>
              )}
            </div>

            <div className={styles.section}>
              <div className={styles.secHeader}>
                <span className={styles.secTitle}>{ARCHIVE.rulesHeading}</span>
              </div>
              {!rulesQuery.data ||
              rulesQuery.isError ||
              (rulesQuery.data.length === 0 && (!channel || rulesQuery.isStale)) ? (
                <div className={styles.cardDesc}>
                  {rulesQuery.isFetching ? ARCHIVE.rulesLoading : ARCHIVE.rulesUnavailable}
                </div>
              ) : rulesQuery.data.length > 0 ? (
                rulesQuery.data.map((item: MemoryItemData) => (
                  <div key={item.id} className={styles.cardNormal}>
                    {item.summary && <div className={styles.cardTitle}>{item.summary}</div>}
                    <div className={styles.cardDesc}>{item.content}</div>
                  </div>
                ))
              ) : (
                <div className={styles.cardDesc}>{ARCHIVE.rulesEmpty}</div>
              )}
            </div>
          </TabsContent>

          <TabsContent value="overview">
            {(!statsQuery.data || !profileQuery.data) && (
              <div className={styles.cardDesc}>{ARCHIVE.overviewUnavailable}</div>
            )}
            {statsQuery.data && (
              <div className={styles.overview}>
                <div className={styles.overviewItem}>
                  <span className={styles.overviewLabel}>{ARCHIVE.statTotalWords}</span>
                  <span className={styles.overviewValueAccent}>
                    {statsQuery.data.words_total.toLocaleString()}
                  </span>
                </div>
                <div className={styles.overviewItem}>
                  <span className={styles.overviewLabel}>{ARCHIVE.statChapters}</span>
                  <span className={styles.overviewValue}>{statsQuery.data.chapters}</span>
                </div>
                <div className={styles.overviewItem}>
                  <span className={styles.overviewLabel}>{ARCHIVE.statCharacters}</span>
                  <span className={styles.overviewValue}>{statsQuery.data.characters}</span>
                </div>
                <div className={styles.overviewItem}>
                  <span className={styles.overviewLabel}>{ARCHIVE.statConfirmedSettings}</span>
                  <span className={styles.overviewValue}>{statsQuery.data.memory_items}</span>
                </div>
              </div>
            )}

            {profileQuery.data && (
              <dl className={styles.profileRows}>
                {work?.title && (
                  <div className={styles.profileRow}>
                    <dt>{ARCHIVE.profileTitle}</dt>
                    <dd>{work.title}</dd>
                  </div>
                )}
                {work?.genre && (
                  <div className={styles.profileRow}>
                    <dt>{ARCHIVE.profileGenre}</dt>
                    <dd>{work.genre}</dd>
                  </div>
                )}
                {profileQuery.data.premise && (
                  <div className={styles.profileRow}>
                    <dt>{ARCHIVE.profilePremise}</dt>
                    <dd>{profileQuery.data.premise}</dd>
                  </div>
                )}
                {profileQuery.data.theme && (
                  <div className={styles.profileRow}>
                    <dt>{ARCHIVE.profileTheme}</dt>
                    <dd>
                      <MarkdownText text={profileQuery.data.theme} />
                    </dd>
                  </div>
                )}
                {profileQuery.data.main_goal && (
                  <div className={styles.profileRow}>
                    <dt>{ARCHIVE.profileMainGoal}</dt>
                    <dd>{profileQuery.data.main_goal}</dd>
                  </div>
                )}
                {profileQuery.data.tone_preference && (
                  <div className={styles.profileRow}>
                    <dt>{ARCHIVE.profileTone}</dt>
                    <dd>{profileQuery.data.tone_preference}</dd>
                  </div>
                )}
              </dl>
            )}
          </TabsContent>

          <TabsContent value="pending">
            {!adoptionReady && <div className={styles.cardDesc}>{ARCHIVE.pendingNotReady}</div>}
            {pendingAdoptions.length > 0 ? (
              <AdoptionCards
                entries={pendingAdoptions}
                compact
                readOnly={!adoptionReady}
                pendingActionKey={pendingActionKey}
                onAction={onAdoption}
              />
            ) : adoptionReady ? (
              <EmptyState compact title={ARCHIVE.pendingEmptyTitle} />
            ) : null}
          </TabsContent>
        </div>
      </Tabs>
    </aside>
  );
}
