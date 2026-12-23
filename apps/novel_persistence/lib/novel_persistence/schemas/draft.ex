defmodule NovelPersistence.Schemas.Draft do
  @moduledoc """
  Ecto schema for `drafts` table — Scene 所属正式正文的唯一文档内容。
  Draft 必须归属到一个 Scene。正式写入直接是 ACCEPTED/EDITED_ACCEPTED；旧 Draft
  仅当被新的正式版本替代时标记 SUPERSEDED，不再有候选生命周期。

  ## ADR refs
  - 21-novel-object-model.md §5.4 — Draft 对象定义
  - 07-consistency-and-concurrency.md — revision 乐观锁
  - 2026-12-19 P1 设计对账边界（VS-04）
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias NovelFoundation.Enums.AdoptionStatus

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "drafts" do
    field(:work_id, :binary_id)
    field(:scene_id, :binary_id)
    field(:document, NovelPersistence.ProseDocumentType)
    field(:status, :string)
    field(:revision, :integer, default: 1)

    timestamps(type: :utc_datetime_usec)
  end

  def changeset(draft, attrs) do
    draft
    |> cast(attrs, [:work_id, :scene_id, :document, :status, :revision])
    |> validate_required([:work_id, :scene_id, :document, :status])
    |> validate_change(:document, fn :document, document ->
      if NovelDomain.ProseText.present?(document), do: [], else: [document: "can't be blank"]
    end)
    |> validate_inclusion(:status, formal_or_superseded())
    |> validate_formal_status()
    |> unique_constraint([:work_id, :scene_id], name: :drafts_one_current_per_scene_uq)
    |> optimistic_lock(:revision)
  end

  # 2026-12-19 作者确认：正式 Draft 不再带候选生命周期。新写入的 Draft 必须
  # 直接是正式正文（ACCEPTED / EDITED_ACCEPTED），不能默认 TENTATIVE；已有
  # 正式稿只在被新的正式稿替换时标记 SUPERSEDED。旧 7 态转换矩阵不再驱动。
  defp formal_or_superseded do
    [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted(), AdoptionStatus.superseded()]
  end

  defp validate_formal_status(changeset) do
    to = get_field(changeset, :status)
    from = to_string(changeset.data.status)

    cond do
      to in [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()] ->
        changeset

      to == AdoptionStatus.superseded() and
          from in [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()] ->
        changeset

      true ->
        add_error(
          changeset,
          :status,
          "draft must be formally accepted; legacy candidate states are read-only"
        )
    end
  end

  @doc "Mark an accepted draft as superseded by a newer formal revision."
  def supersede_changeset(draft), do: changeset(draft, %{status: AdoptionStatus.superseded()})
end
