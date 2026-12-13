defmodule NovelDomain.WorkProfileEdit do
  @moduledoc "作品资料的一次直接保存。操作绑定所见版本，重复提交与修改内容分别核定。"
  alias NovelDomain.{AuthorLiteral, WorkProfile}

  @type_name "edit_work_profile"
  @enforce_keys [:key, :action, :changes, :fingerprint]
  defstruct @enforce_keys

  def type, do: @type_name

  def offer(%{id: id, revision: revision}) do
    %{
      "action_type" => @type_name,
      "action_id" => Enum.join([@type_name, id, revision], ":"),
      "revision" => revision
    }
  end

  def prepare(%{"submission_id" => key, "fields" => fields} = input)
      when is_binary(key) and byte_size(key) in 1..128 do
    with {:ok, changes} <- WorkProfile.edit(fields) do
      action = Map.take(input, ~w(action_id action_type revision))

      fingerprint =
        {action, changes} |> :erlang.term_to_binary([:deterministic]) |> AuthorLiteral.hash()

      {:ok,
       %__MODULE__{
         key: @type_name <> ":" <> key,
         action: action,
         changes: changes,
         fingerprint: fingerprint
       }}
    end
  end

  def prepare(_), do: {:error, :invalid_work_profile}

  def check(%__MODULE__{action: action}, work) do
    if action == offer(work), do: :ok, else: {:error, :revision_conflict}
  end

  def record(edit, before, after_work) do
    fields = Map.keys(edit.changes)

    %{
      "material_kind" => @type_name,
      "fingerprint" => edit.fingerprint,
      "from_revision" => before.revision,
      "revision" => after_work.revision,
      "before" => snapshot(before, fields),
      "after" => snapshot(after_work, fields)
    }
  end

  defp snapshot(work, fields) do
    Map.new(fields, fn
      :cover -> {"cover", if(work.cover, do: AuthorLiteral.hash(work.cover))}
      field -> {Atom.to_string(field), Map.fetch!(work, field)}
    end)
  end
end
