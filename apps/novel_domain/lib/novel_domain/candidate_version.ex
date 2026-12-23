defmodule NovelDomain.CandidateVersion do
  @moduledoc """
  一次真实交付的稿件。版本只负责核对身份、写入目标、修改内容和采纳凭据。
  持久记录在这里转成值，比较过程不根据书名、时间接近或内容相似度猜测。
  """
  alias NovelDomain.ProseCandidate

  defmodule Source do
    @moduledoc "核实直接上一稿所需的交付身份。"
    @enforce_keys [:ref, :session, :turn]
    defstruct [:ref, :session, :turn]
  end

  @prose "prose_fragment"
  @artifact_prefix "artifact:"

  @enforce_keys [
    :source,
    :kind,
    :call,
    :title,
    :delivered,
    :text,
    :target,
    :revision
  ]
  defstruct @enforce_keys

  def reference(id), do: @artifact_prefix <> id
  def ref(%__MODULE__{source: source}), do: source.ref

  def source(entry) do
    %Source{
      ref: reference(entry["artifact_id"]),
      session: entry["source_session_id"],
      turn: entry["source_turn_ref"]
    }
  end

  def from_entry(entry) do
    source = source(entry)
    {kind, text, target, revision} = content(entry["artifact_type"], entry["payload"] || %{})

    %__MODULE__{
      source: source,
      kind: kind,
      call: entry["source_tool_result_ref"],
      title: entry["title"],
      delivered: entry["source_delivered_at"],
      text: text,
      target: target,
      revision: revision
    }
  end

  defp content(@prose, payload) do
    case ProseCandidate.revision_body(payload) do
      {:ok, body} ->
        plan = Map.drop(payload, ~w(body revision_of origin author_source material_basis))
        {:prose, body, plan, revision(payload["revision_of"])}

      _ ->
        kind = if ProseCandidate.qualified?(payload), do: :prose, else: :unreadable
        {kind, nil, nil, nil}
    end
  end

  defp content("outline", %{"main_outline" => %{"volume_plans" => [plan]}} = payload) do
    {:volume_plan, nil, plan["target_ref"], payload["revision_of"]}
  end

  defp content(_, _), do: {:unreadable, nil, nil, nil}

  defp revision(
         %{
           "artifact_ref" => ref,
           "base_hash" => hash,
           "source_session_id" => session,
           "source_turn_ref" => turn,
           "source_tool_result_ref" => call
         } = revision
       ) do
    if Enum.all?([session, turn, call], &(is_binary(&1) and &1 != "")),
      do:
        {ref, session, turn, call, get_in(revision, ["edit_source", "original_hash"]) || hash,
         get_in(revision, ["edit_source", "edited_chapter_title"])}
  end

  defp revision(_), do: nil

  def revision_parent(
        %__MODULE__{
          kind: :volume_plan,
          target: target,
          revision: %{
            "artifact_ref" => ref,
            "source_session_id" => session,
            "source_turn_ref" => turn,
            "source_tool_result_ref" => call
          }
        },
        versions
      ) do
    case versions[ref] do
      %__MODULE__{
        kind: :volume_plan,
        target: ^target,
        call: ^call,
        source: %Source{session: ^session, turn: ^turn}
      } ->
        ref

      _ ->
        nil
    end
  end

  def revision_parent(
        %__MODULE__{revision: {parent, session, turn, call, hash, title}, target: target},
        versions
      ) do
    with %__MODULE__{
           kind: :prose,
           source: %Source{session: ^session, turn: ^turn},
           call: ^call,
           target: previous,
           text: text
         }
         when is_binary(text) <- versions[parent],
         ^hash <- ProseCandidate.body_hash(text),
         {:ok, ^target} <-
           if(is_nil(title),
             do: {:ok, previous},
             else: NovelDomain.ProseCreation.retitle(previous, title)
           ) do
      parent
    else
      _ -> nil
    end
  end

  def revision_parent(_, _), do: nil

  def description(version) do
    %{
      "artifact_ref" => ref(version),
      "title" => version.title,
      "source_delivered_at" => version.delivered
    }
    |> Map.reject(fn {_, v} -> is_nil(v) end)
  end
end
