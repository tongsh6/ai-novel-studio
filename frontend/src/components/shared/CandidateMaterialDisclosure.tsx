// Design: docs/design/ui/42-card-system.md §4、§4.4 及实际材料依据, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 41§3-workbench-default (WBd01)
import { useState } from "react";
import type { Channel } from "phoenix";
import { useQuery } from "@tanstack/react-query";
import { getCandidateMaterials } from "../../lib/socket";
import {
  MaterialReadStatus,
  type ArchiveAssetFact,
  type CandidateMaterials,
} from "../../lib/schemas";
import { evidenceValue, MaterialKind, type MaterialView } from "../../lib/candidateDecision";
import { WORKBENCH, assetFieldLabels } from "../../lib/copy";
import { Button } from "../ui";
import styles from "./CandidateMaterialDisclosure.module.css";

function CandidateMaterialDetails({
  channel,
  workId,
  artifactId,
}: {
  channel: Channel;
  workId: string;
  artifactId: string;
}) {
  const query = useQuery({
    queryKey: ["candidate-materials", workId, artifactId],
    queryFn: () => getCandidateMaterials(channel, workId, artifactId),
    retry: false,
  });
  if (query.isPending)
    return <div className={styles.effect}>{WORKBENCH.adoptionMaterialLoading}</div>;
  if (query.isError)
    return <div className={styles.effect}>{WORKBENCH.adoptionMaterialUnavailable}</div>;
  return (
    <div className={styles.body}>
      <div className={styles.effect}>
        {WORKBENCH.adoptionMaterialHistorical}
        {query.data.evidence.some((source) => source.available && source.chapter_context) &&
          WORKBENCH.adoptionMaterialChapterCaution}
      </div>
      {query.data.evidence.map((source, index) => (
        <MaterialRecord key={index} source={source} />
      ))}
    </div>
  );
}

function MaterialRecord({ source }: { source: CandidateMaterials["evidence"][number] }) {
  const kind = WORKBENCH.adoptionMaterialKinds[source.kind] ?? WORKBENCH.adoptionDefaultType;
  if (!source.available) {
    return (
      <div className={styles.revisionItem}>
        <div className={styles.revisionLabel}>{kind}</div>
        <div className={styles.effect}>{WORKBENCH.adoptionMaterialUnavailable}</div>
      </div>
    );
  }

  const { offset, returned, total } = source.coverage;
  const heading = (
    <>
      {kind}
      {source.label ? ` · ${source.label}` : ""}
      <time className={styles.recordTime} dateTime={source.recorded_at}>
        {WORKBENCH.adoptionMaterialRecordedAt(source.recorded_at)}
      </time>
      {source.read_status !== MaterialReadStatus.ok && (
        <span className={styles.effect}> · {WORKBENCH.adoptionMaterialPartial}</span>
      )}
      {!source.facts && offset !== undefined && returned !== undefined && total !== undefined && (
        <span className={styles.recordRange}>
          {WORKBENCH.adoptionMaterialRange(offset, returned, total)}
        </span>
      )}
    </>
  );
  const content = source.facts ? (
    <ArchiveEvidenceFacts kind={source.kind} facts={source.facts} />
  ) : (
    <div className={styles.proseText}>{source.text || WORKBENCH.adoptionMaterialChapterEmpty}</div>
  );

  if (source.kind !== MaterialKind.chapter) {
    return (
      <div className={styles.revisionItem}>
        <div className={styles.revisionLabel}>{heading}</div>
        {content}
      </div>
    );
  }

  return (
    <details className={styles.materialRecord}>
      <summary>{heading}</summary>
      {source.chapter_context && (
        <details className={styles.chapterNote}>
          <summary>{WORKBENCH.adoptionMaterialChapterContext}</summary>
          <div className={styles.proseText}>{source.chapter_context}</div>
        </details>
      )}
      {content}
    </details>
  );
}

function ArchiveEvidenceFacts({ kind, facts }: { kind: string; facts: ArchiveAssetFact[] }) {
  const showValue = (raw: unknown, field?: string): React.ReactNode => {
    const value = evidenceValue(kind, field, raw);
    if (Array.isArray(value)) {
      return value.length
        ? value.map((item, index) => <div key={index}>{showValue(item)}</div>)
        : WORKBENCH.emptyList;
    }
    if (value !== null && typeof value === "object") {
      const fields = Object.entries(value);
      return fields.length
        ? fields.map(([field, item]) => (
            <div key={field}>
              <div className={styles.revisionLabel}>{assetFieldLabels[field] ?? field}</div>
              <div className={styles.proseText}>{showValue(item)}</div>
            </div>
          ))
        : WORKBENCH.emptyObject;
    }
    if (value === null || value === undefined) return WORKBENCH.characterFieldEmpty;
    if (value === "") return WORKBENCH.emptyString;
    return typeof value === "string"
      ? value
      : typeof value === "number" || typeof value === "boolean"
        ? String(value)
        : WORKBENCH.characterFieldEmpty;
  };
  return (
    <div className={styles.body}>
      {facts.map((fact, index) => (
        <div key={index} className={styles.revisionItem}>
          {"data" in fact ? (
            Object.entries(fact.data).map(([field, value]) => (
              <div key={field}>
                <div className={styles.revisionLabel}>{assetFieldLabels[field] ?? field}</div>
                <div className={styles.proseText}>{showValue(value, field)}</div>
              </div>
            ))
          ) : (
            <>
              <div className={styles.revisionLabel}>
                {assetFieldLabels[String(fact.path[0])] ?? fact.path[0]}
                {fact.path
                  .slice(1)
                  .map((part) =>
                    typeof part === "number" ? WORKBENCH.itemPosition(part + 1) : ` · ${part}`,
                  )}
                {WORKBENCH.adoptionAssetPart(fact.part_index + 1, fact.part_count)}
              </div>
              <div className={styles.proseText}>
                {showValue(
                  fact.value,
                  fact.path.length === 1 && fact.text_offset === undefined
                    ? String(fact.path[0])
                    : undefined,
                )}
              </div>
            </>
          )}
        </div>
      ))}
    </div>
  );
}

export function CandidateMaterialDisclosure({
  material,
  channel,
  workId,
}: {
  material: MaterialView;
  channel?: Channel | null;
  workId?: string | null;
}) {
  const [open, setOpen] = useState(false);
  const { basis, original, hasTarget, edited, artifactId } = material;
  return (
    <div className={styles.body}>
      {original && <div className={styles.effect}>{WORKBENCH.adoptionMaterialAuthorText}</div>}
      <div className={styles.effect}>
        {basis !== null
          ? basis > 0
            ? WORKBENCH.adoptionMaterialCount(basis)
            : original || hasTarget
              ? null
              : WORKBENCH.adoptionMaterialNone
          : WORKBENCH.adoptionMaterialHistoricalUnknown}
      </div>
      {edited && basis !== null && basis > 0 && (
        <div className={styles.effect}>{WORKBENCH.adoptionMaterialEdited}</div>
      )}
      {basis !== null && basis > 0 && channel && workId && (
        <>
          <Button variant="ghost" size="sm" onClick={() => setOpen(!open)}>
            {open ? WORKBENCH.adoptionMaterialHide : WORKBENCH.adoptionMaterialShow}
          </Button>
          {open && (
            <CandidateMaterialDetails channel={channel} workId={workId} artifactId={artifactId} />
          )}
        </>
      )}
    </div>
  );
}
