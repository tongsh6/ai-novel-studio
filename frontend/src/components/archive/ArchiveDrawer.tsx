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
import type {
  AdoptionAction,
  AdoptionEdit,
  AdoptionInboxEntry,
  StructureCorrectionAction,
} from "../../lib/schemas";
import { ARCHIVE, COMMON, settingTypeName } from "../../lib/copy";
import { useAppStore } from "../../lib/store";
import { workTocQuery } from "../../lib/readingProjectionQuery";
import { workFactQuery, worksQuery } from "../../lib/works";
import { AdoptionDecisionInbox } from "../shared/AdoptionCards";
import { MarkdownText } from "../shared/MarkdownText";
import {
  Button,
  Dialog,
  DialogBody,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  EmptyState,
  Tabs,
  TabsContent,
  TabsList,
  TabsTrigger,
} from "../ui";
import styles from "./ArchiveDrawer.module.css";

function settingCard(item: MemoryItemData) {
  const category = settingTypeName(item.type);
  const version = item.version;
  const revised = version !== undefined && version > 1;
  return (
    <div key={item.id} className={styles.cardNormal}>
      {category && <div className={styles.cardMeta}>{category}</div>}
      {item.summary && (
        <div className={revised ? styles.cardDesc : styles.cardTitle}>
          {revised ? ARCHIVE.settingName(item.summary) : item.summary}
        </div>
      )}
      {revised && <div className={styles.cardTitle}>{ARCHIVE.currentSetting(version)}</div>}
      <div className={styles.cardDesc}>{item.content}</div>
    </div>
  );
}

export interface ArchiveDrawerProps {
  channel: Channel | null;
  workId: string | null;
  pendingAdoptions: AdoptionInboxEntry[];
  pendingDecisionCount: number;
  adoptionReady: boolean;
  structureActionsReady: boolean;
  onCorrectChapter?: (action: StructureCorrectionAction) => void;
  pendingActionKey: string | null;
  onAdoption?: (action: AdoptionAction, editedContent?: AdoptionEdit) => void;
}

export function ArchiveDrawer({
  channel,
  workId,
  pendingAdoptions,
  pendingDecisionCount,
  adoptionReady,
  structureActionsReady,
  onCorrectChapter,
  pendingActionKey,
  onAdoption,
}: ArchiveDrawerProps) {
  const [tab, setTab] = useState("toc");
  const [selectedCorrection, setSelectedCorrection] = useState<{
    channel: Channel;
    actionId: string;
  } | null>(null);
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

  const canCorrect =
    structureActionsReady &&
    channel !== null &&
    !!onCorrectChapter &&
    tocQuery.isSuccess &&
    !tocQuery.isStale &&
    !tocQuery.isFetching &&
    pendingActionKey === null;
  const dialogOpen = selectedCorrection !== null && selectedCorrection.channel === channel;
  const confirmation =
    dialogOpen && selectedCorrection
      ? (tocQuery.data?.volumes
          .flatMap((volume) => volume.chapters)
          .flatMap((chapter) =>
            chapter.available_actions
              .filter((action) => action.action_id === selectedCorrection.actionId)
              .map((action) => ({ chapter, action })),
          )[0] ?? null)
      : null;

  return (
    <aside className={styles.panel} aria-label={ARCHIVE.panelLabel}>
      <Tabs value={tab} onValueChange={setTab}>
        <TabsList className={styles.tabsList}>
          <TabsTrigger value="overview">{ARCHIVE.tabOverview}</TabsTrigger>
          <TabsTrigger value="toc">{ARCHIVE.tabToc}</TabsTrigger>
          <TabsTrigger value="characters">
            {ARCHIVE.tabCharacters}
            {charactersQuery.data && !charactersQuery.isStale && !charactersQuery.isError
              ? ` (${charactersQuery.data.length})`
              : ""}
          </TabsTrigger>
          <TabsTrigger value="settings">{ARCHIVE.tabSettings}</TabsTrigger>
          <TabsTrigger value="pending" accent={pendingDecisionCount > 0}>
            {ARCHIVE.tabPending}
            {adoptionReady ? ` (${pendingDecisionCount})` : ""}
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
                <div key={vol.slot_ref} className={styles.section}>
                  <div className={styles.volumeHeader}>
                    <span className={styles.positionLabel}>{vol.position_label}</span>
                    <span className={styles.volumeTitle}>{vol.title}</span>
                  </div>
                  {vol.id === null && (
                    <div className={styles.cardDesc}>{ARCHIVE.tocUnknownVolume}</div>
                  )}
                  {vol.blueprint_text && (
                    <details className={styles.volumeBlueprint}>
                      <summary>{ARCHIVE.tocVolumeBlueprint}</summary>
                      <div className={styles.blueprintContent}>
                        <MarkdownText text={vol.blueprint_text} />
                      </div>
                    </details>
                  )}
                  {vol.chapters.map((ch) => (
                    <div key={ch.slot_ref} className={styles.chapterRow}>
                      <button
                        type="button"
                        className={styles.cardItem}
                        disabled={ch.id === null}
                        onClick={() => {
                          if (ch.id !== null) openReading(ch.id);
                        }}
                      >
                        <div className={styles.chapterTitle}>
                          <span className={styles.positionLabel}>{ch.position_label}</span>
                          <span className={styles.cardTitle}>{ch.title}</span>
                        </div>
                        {ch.summary && <div className={styles.cardSummaryClamp}>{ch.summary}</div>}
                        {ch.plan_text && <div className={styles.cardDesc}>{ch.plan_text}</div>}
                      </button>
                      <div className={styles.chapterFooter}>
                        <span className={styles.cardMeta}>
                          {ch.id === null
                            ? ARCHIVE.tocEmptyChapterPosition
                            : ch.has_prose
                              ? ARCHIVE.tocWordsSuffix(ch.word_count)
                              : ARCHIVE.tocNoAcceptedProse}
                        </span>
                        {canCorrect &&
                          channel &&
                          ch.available_actions.map((action) => (
                            <Button
                              key={action.action_id}
                              variant="ghost"
                              size="sm"
                              onClick={() =>
                                setSelectedCorrection({ channel, actionId: action.action_id })
                              }
                            >
                              {ARCHIVE.removeEmptyChapter}
                            </Button>
                          ))}
                      </div>
                    </div>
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
                foreshadowingQuery.data.map(settingCard)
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
                rulesQuery.data.map(settingCard)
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
                {profileQuery.data.main_outline_text && (
                  <div className={styles.profileRow}>
                    <dt>{ARCHIVE.profileMainOutline}</dt>
                    <dd>
                      <MarkdownText text={profileQuery.data.main_outline_text} />
                    </dd>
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
              <AdoptionDecisionInbox
                entries={pendingAdoptions}
                channel={channel}
                workId={workId}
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
      <Dialog
        open={dialogOpen}
        onOpenChange={(open) => {
          if (!open) setSelectedCorrection(null);
        }}
      >
        <DialogHeader title={ARCHIVE.removeEmptyChapterTitle} />
        <DialogBody>
          <DialogDescription>
            {confirmation
              ? ARCHIVE.removeEmptyChapterDescription(
                  COMMON.positionedTitle(
                    confirmation.chapter.position_label,
                    confirmation.chapter.title,
                  ),
                )
              : ARCHIVE.removeEmptyChapterChanged}
          </DialogDescription>
        </DialogBody>
        <DialogFooter>
          <Button onClick={() => setSelectedCorrection(null)}>{COMMON.cancel}</Button>
          <Button
            variant="danger"
            disabled={!confirmation || !canCorrect}
            onClick={() => {
              if (!confirmation || !canCorrect) return;
              setSelectedCorrection(null);
              onCorrectChapter?.(confirmation.action);
            }}
          >
            {ARCHIVE.removeEmptyChapterConfirm}
          </Button>
        </DialogFooter>
      </Dialog>
    </aside>
  );
}
