// Design: docs/design/ui/43-structure-panel.md §3、§5.0.0, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 43§5-structure-panel-expanded (ATnmR)
import { useState, useLayoutEffect, useRef } from "react";
import { usePeople } from "../../hooks/usePeople";
import { PeoplePanel, FocusedDrafts } from "./PeoplePanel";
import { WorkOverview } from "./WorkOverview";
import type { WorkDecisionsController } from "../../hooks/useWorkDecisions";
import { DecisionLookup } from "../../lib/workDecisions";
import { DecisionShelf, RelatedDecisions } from "./DecisionShelf";
import { useQuery } from "@tanstack/react-query";
import { BookOpen } from "lucide-react";
import type { Channel } from "phoenix";
import { getForeshadowing, getRules, getWorkStats, type MemoryItemData } from "../../lib/socket";
import type {
  AdoptionAction,
  AdoptionEdit,
  AdoptionInboxEntry,
  StructureCorrectionAction,
} from "../../lib/schemas";
import {
  ARCHIVE,
  COMMON,
  PROFILE,
  PEOPLE,
  WORK_DECISIONS,
  bookPlanSummary,
  settingTypeName,
} from "../../lib/copy";
import { useAppStore } from "../../lib/store";
import { workTocQuery } from "../../lib/readingProjectionQuery";
import { workFactQuery, workProfileQuery } from "../../lib/works";
import { AdoptionDecisionInbox } from "../shared/AdoptionDecisionInbox";
import type { CandidateEditing } from "../shared/AdoptionCards";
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

function settingCard(item: MemoryItemData, decisions?: WorkDecisionsController) {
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
      {decisions && (
        <RelatedDecisions
          controller={decisions}
          lookup={DecisionLookup.setting(item.id, item.summary)}
        />
      )}
    </div>
  );
}

export interface ArchiveDrawerProps {
  decisions?: WorkDecisionsController;
  channel: Channel | null;
  workId: string | null;
  sessionId?: string | null;
  readOnlySession?: boolean;
  prepareDiscussion?: (text: string) => void;
  hasDraft?: boolean;
  pendingAdoptions: AdoptionInboxEntry[];
  pendingDecisionCount: number;
  adoptionReady: boolean;
  structureActionsReady: boolean;
  onCorrectChapter?: (action: StructureCorrectionAction) => void;
  pendingActionKey: string | null;
  editing?: CandidateEditing;
  draftSources?: ReadonlyMap<string, AdoptionInboxEntry>;
  onAdoption?: (action: AdoptionAction, editedContent?: AdoptionEdit) => void;
}

export function ArchiveDrawer({
  decisions,
  channel,
  workId,
  sessionId = null,
  readOnlySession = false,
  prepareDiscussion,
  hasDraft,
  pendingAdoptions,
  pendingDecisionCount,
  adoptionReady,
  structureActionsReady,
  onCorrectChapter,
  pendingActionKey,
  editing,
  draftSources,
  onAdoption,
}: ArchiveDrawerProps) {
  const [tab, setTab] = useState("toc");
  const contents = useRef<HTMLDivElement>(null);
  useLayoutEffect(() => {
    if (contents.current) contents.current.scrollTop = 0;
  }, [tab]);
  const [selectedCorrection, setSelectedCorrection] = useState<{
    channel: Channel;
    actionId: string;
  } | null>(null);
  const { openReading } = useAppStore();
  const tocQuery = useQuery(workTocQuery(tab === "toc" ? channel : null, workId));
  const profileQuery = useQuery(workProfileQuery(channel, workId, sessionId));
  const statsQuery = useQuery(workFactQuery(channel, workId, "stats", getWorkStats));
  const profile = profileQuery.data;
  const counts = statsQuery.isSuccess && !statsQuery.isStale ? statsQuery.data : undefined;
  const plan = profile && statsQuery.data ? bookPlanSummary(profile, statsQuery.data) : "";
  const people = usePeople(
    { channel: tab === "characters" ? channel : null, workId },
    pendingAdoptions,
  );
  const foreshadowingQuery = useQuery(
    workFactQuery(tab === "settings" ? channel : null, workId, "foreshadowing", getForeshadowing),
  );
  const rulesQuery = useQuery(
    workFactQuery(tab === "settings" ? channel : null, workId, "rules", getRules),
  );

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
      <Tabs
        value={tab}
        onValueChange={(value) => {
          people.focusDrafts(null);
          setTab(value);
        }}
      >
        <TabsList className={styles.tabsList}>
          <TabsTrigger value="overview">{ARCHIVE.tabOverview}</TabsTrigger>
          <TabsTrigger value="toc">{ARCHIVE.tabToc}</TabsTrigger>
          <TabsTrigger value="characters">
            {ARCHIVE.tabCharacters}
            {people.count ? " " + people.count : ""}
          </TabsTrigger>
          <TabsTrigger value="settings">
            {ARCHIVE.tabSettings}
            {counts?.settings ? " " + counts.settings : ""}
          </TabsTrigger>
          <TabsTrigger value="pending" accent={adoptionReady && pendingDecisionCount > 0}>
            {ARCHIVE.tabPending}
            {adoptionReady && pendingDecisionCount > 0
              ? ` · ${WORK_DECISIONS.pending(pendingDecisionCount)}`
              : ""}
          </TabsTrigger>
        </TabsList>

        <div className={styles.content} ref={contents}>
          <TabsContent value="toc">
            {plan && <div className={styles.cardDesc}>{plan}</div>}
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
                      {decisions && ch.id && (
                        <RelatedDecisions
                          controller={decisions}
                          lookup={DecisionLookup.chapter(ch.id)}
                        />
                      )}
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
            <PeoplePanel
              view={people}
              prepareDiscussion={prepareDiscussion}
              hasDraft={hasDraft}
              channel={channel}
              workId={workId}
              decisions={decisions}
              openDrafts={(scope) => {
                people.focusDrafts(scope);
                setTab("pending");
              }}
            />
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
                foreshadowingQuery.data.map((item) => settingCard(item, decisions))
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
                rulesQuery.data.map((item) => settingCard(item, decisions))
              ) : (
                <div className={styles.cardDesc}>{ARCHIVE.rulesEmpty}</div>
              )}
            </div>
          </TabsContent>

          <TabsContent value="overview">
            {profile ? (
              <WorkOverview
                key={JSON.stringify([workId, sessionId])}
                book={profile}
                stats={statsQuery.data}
                channel={channel}
                session={sessionId}
                writable={!!sessionId && !readOnlySession}
                ready={
                  adoptionReady &&
                  !profileQuery.isFetching &&
                  !profileQuery.isStale &&
                  !profileQuery.isError
                }
                onDiscuss={prepareDiscussion ? () => prepareDiscussion(PROFILE.prompt) : undefined}
                hasDraft={hasDraft}
              />
            ) : (
              <div className={styles.cardDesc}>
                {profileQuery.isPending ? PROFILE.loading : PROFILE.error}
              </div>
            )}
            {(profileQuery.isError || statsQuery.isError) && (
              <Button
                size="sm"
                onClick={() => {
                  void profileQuery.refetch();
                  void statsQuery.refetch();
                }}
              >
                {PROFILE.retry}
              </Button>
            )}
          </TabsContent>

          <TabsContent value="pending">
            <DecisionShelf
              controller={decisions}
              hasProposals={!!people.focus || pendingAdoptions.length > 0}
            >
              {people.focus && (
                <FocusedDrafts
                  focus={people.focus}
                  back={() => {
                    // 新建稿可能刚被采纳。按原字样回查当前名单，不能把同名当成刚才选中的人物。
                    if (people.selection && !people.selection.characterId) {
                      people.setText(people.selection.name);
                      people.select(null);
                    }
                    people.focusDrafts(null);
                    setTab("characters");
                  }}
                  clear={() => people.focusDrafts(null)}
                />
              )}
              {!adoptionReady && <div className={styles.cardDesc}>{ARCHIVE.pendingNotReady}</div>}
              {people.filtered.length > 0 ? (
                <AdoptionDecisionInbox
                  draftSources={draftSources}
                  editing={editing}
                  entries={people.filtered}
                  channel={channel}
                  workId={workId}
                  compact
                  readOnly={!adoptionReady || readOnlySession}
                  pendingActionKey={pendingActionKey}
                  onAction={onAdoption}
                />
              ) : adoptionReady ? (
                <EmptyState
                  compact
                  title={people.focus ? PEOPLE.noDrafts : ARCHIVE.pendingEmptyTitle}
                />
              ) : null}
            </DecisionShelf>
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
