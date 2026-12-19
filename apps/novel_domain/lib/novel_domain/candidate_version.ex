defmodule NovelDomain.CandidateVersion do
  @moduledoc """
  一次真实交付的稿件。版本只负责核对身份、写入目标、修改内容和采纳凭据。
  持久记录在这里转成值，比较过程不根据书名、时间接近或内容相似度猜测。
  """
  alias NovelDomain.ProseCandidate

  defmodule Source do
    @moduledoc "原件的交付身份，同时用于核对作者选择和持久回执。"
    @enforce_keys [:ref, :session, :turn, :interaction]
    defstruct [:ref, :session, :turn, :interaction]
  end

  defmodule Edit do
    @moduledoc "只有作者实际提交过的改句可以参与版本比较。"
    @enforce_keys [:source, :request, :at, :text]
    defstruct [:source, :request, :at, :text]
  end

  @character "character_seed"
  @setting "world_setting"
  @prose "prose_fragment"
  @profile "work_profile"
  @create "create"
  @edit_action "edit_then_accept"
  @accept_action "accept"
  @handoff "adoption_reconsideration"
  @source_keys ~w(candidate_ref source_interaction_ref source_session_id source_turn_ref action_id action_type)
  @artifact_prefix "artifact:"
  @interaction_prefix "interaction:"

  @enforce_keys [
    :source,
    :kind,
    :status,
    :pending,
    :call,
    :title,
    :delivered,
    :text,
    :target,
    :revision,
    :request
  ]
  defstruct @enforce_keys

  def reference(id), do: @artifact_prefix <> id
  def ref(%__MODULE__{source: source}), do: source.ref
  def pending?(%__MODULE__{pending: pending}), do: pending
  def accepted?(%__MODULE__{status: status}), do: status in ["ACCEPTED", "EDITED_ACCEPTED"]

  def source(entry) do
    %Source{
      ref: reference(entry["artifact_id"]),
      session: entry["source_session_id"],
      turn: entry["source_turn_ref"],
      interaction: entry["source_interaction_id"]
    }
  end

  def from_entry(entry) do
    source = source(entry)
    {kind, text, target, revision} = content(entry["artifact_type"], entry["payload"] || %{})

    %__MODULE__{
      source: source,
      kind: kind,
      status: entry["delivery_status"],
      pending: pending_entry?(entry),
      call: entry["source_tool_result_ref"],
      title: entry["title"],
      delivered: entry["source_delivered_at"],
      text: text,
      target: target,
      revision: revision,
      request: request(entry["reconsideration_context"], source)
    }
  end

  # 目标依据包含所有实际写入效果。新建人物的空别名与正式写口保持一致；
  # 对既有人物，省略别名和显式清空是两种操作。
  defp content(@character, payload) do
    changes = if payload["mode"] == @create, do: new_character_fields(payload), else: payload
    {:character, changes["summary"], Map.drop(changes, ~w(summary material_basis)), nil}
  end

  defp content(@setting, payload),
    do: {:setting, payload["content"], Map.drop(payload, ~w(content material_basis)), nil}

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

  defp content(@profile, _), do: {:profile, nil, nil, nil}
  defp content(_, _), do: {:unreadable, nil, nil, nil}

  def new_character_fields(attrs), do: Map.put_new(attrs, "aliases", [])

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

  defp request(
         %{
           "work_id" => work,
           "session_id" => session,
           "turn_ref" => turn,
           "run_id" => run,
           "source" => source
         },
         %Source{session: session, turn: turn}
       ),
       do: {{work, session, turn}, run, source}

  defp request(_, _), do: nil

  def submission(
        {work, _, _} = key,
        %{
          "agent_run_id" => run,
          "submission" => %{"kind" => @handoff, "source" => intent}
        } = record
      ) do
    case intent do
      %{
        "work_id" => ^work,
        "candidate_ref" => ref,
        "source_session_id" => session,
        "source_turn_ref" => turn,
        "source_interaction_ref" => @interaction_prefix <> id
      } ->
        %Edit{
          source: %Source{ref: ref, session: session, turn: turn, interaction: id},
          request: {key, run, Map.take(intent, @source_keys)},
          at: record["submitted_at"],
          text: edited_text(intent)
        }

      _ ->
        nil
    end
  end

  def submission(_, _), do: nil

  defp edited_text(%{
         "action_type" => @edit_action,
         "author_edit" => %{"edited_content" => text}
       }),
       do: text

  defp edited_text(_), do: nil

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

  def carries?(
        %__MODULE__{kind: kind, text: text, target: target},
        %__MODULE__{kind: kind, text: prior, target: target, source: source},
        %Edit{source: source, text: text}
      )
      when kind in [:character, :setting] and is_binary(text), do: text != prior

  def carries?(_, _, _), do: false

  def can_close?(%__MODULE__{kind: kind}, %__MODULE__{kind: kind} = original)
      when kind != :unreadable,
      do: pending?(original)

  def can_close?(_, _), do: false

  def solution(
        %__MODULE__{
          source: %Source{interaction: id, session: session, turn: turn},
          call: call,
          status: status
        } = version,
        %{
          "source_interaction_id" => id,
          "source_session_id" => session,
          "source_turn_ref" => turn,
          "source_tool_result_ref" => call,
          "delivery_status" => status,
          "action_type" => action,
          "adopted_effect" => effect,
          "decision_id" => decision
        }
      )
      when action in [@accept_action, @edit_action] and is_map(effect) do
    if accepted?(version) do
      version
      |> description()
      |> Map.put("title", version.title || "已采纳方案")
      |> Map.put("decision_ref", @interaction_prefix <> decision)
    end
  end

  def solution(_, _), do: nil

  def description(version) do
    %{
      "artifact_ref" => ref(version),
      "title" => version.title,
      "source_delivered_at" => version.delivered
    }
    |> Map.reject(fn {_, v} -> is_nil(v) end)
  end

  defp pending_entry?(%{"eligible_effects" => effects}) when is_list(effects), do: effects != []
  defp pending_entry?(%{"delivery_status" => "TENTATIVE"}), do: true
  defp pending_entry?(_), do: false
end
