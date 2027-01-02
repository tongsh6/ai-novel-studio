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

    {kind, text, target, revision} = content_for(entry)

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

  defp content_for(%{"artifact_type" => "character_seed"} = entry), do: character_content(entry)
  defp content_for(%{"artifact_type" => "world_setting"} = entry), do: rule_content(entry)

  defp content_for(entry),
    do: content(entry["artifact_type"], entry["payload"] || %{})

  @doc "同一交付内按实际会话和投递辨认手改。原话、正文和题名均不参与认领。"
  def submitted_key(id, session, turn) when is_binary(session) and is_binary(turn),
    do: NovelFoundation.ID.derived_uuid({:submitted_edit, id, session, turn})

  def submitted_source(session, turn),
    do: %{
      "kind" => "submitted_edit",
      "session_id" => session,
      "author_input_ref" => "author_input:" <> turn
    }

  def prose_hash(%{
        "artifact_id" => id,
        "edit_source" => %{
          "session_id" => session,
          "author_input_ref" => "author_input:" <> turn
        }
      }),
      do: submitted_key(id, session, turn)

  def prose_hash(%{"payload" => %{"body" => body}}), do: ProseCandidate.body_hash(body)

  def structured_hash(
        id,
        _,
        %{
          "kind" => "submitted_edit",
          "session_id" => session,
          "author_input_ref" => "author_input:" <> turn
        },
        _
      ),
      do: submitted_key(id, session, turn)

  def structured_hash(id, payload, source, edit) do
    ProseCandidate.body_hash(
      :erlang.term_to_binary({id, source, payload, edit}, [:deterministic])
    )
  end

  @doc "独立新人以实际交付根为创建意图，已有身份仍使用原人物及正式版本。"
  def character_intent(%{"artifact_id" => id, "payload" => payload}) do
    case payload do
      %{
        "mode" => "revise",
        "revision" => %{"basis" => %{"ref" => "character:" <> person, "version" => version}}
      } ->
        {:existing, person, version}

      %{"mode" => "create", "profile_for" => %{"ref" => "character:" <> person}} ->
        {:existing, person, :first_profile}

      %{"mode" => "create"} when not is_map_key(payload, "profile_for") ->
        {:new, get_in(payload, ["revision_of", "creation_intent_ref"]) || reference(id)}

      _ ->
        nil
    end
  end

  @doc "仅供应用事务和互斥资格。独立新人未正式采用时不供应此派生人物编号。"
  def character_target_id(work, entry) do
    case character_intent(entry) do
      {:existing, id, _} -> id
      {:new, root} -> NovelFoundation.ID.derived_uuid({:character_creation_intent, work, root})
      _ -> nil
    end
  end

  @rule_categories ~w(world_rule style_rule constraint)

  @doc "同一创建意图或同一正式规则决定规则稿的正式目标；未采用的新规则稿不占正式编号。"
  def rule_intent(%{"artifact_id" => id, "payload" => payload}) when is_map(payload) do
    case payload do
      %{"category" => "world_rule", "replacement" => %{"basis" => %{"ref" => "memory:" <> rule}}}
      when rule != "" ->
        {:replace, "memory:" <> rule}

      %{"category" => category, "content" => content}
      when category in @rule_categories and is_binary(content) ->
        {:new, category, get_in(payload, ["revision_of", "creation_intent_ref"]) || reference(id)}

      _ ->
        nil
    end
  end

  def rule_intent(_), do: nil

  @doc "仅供应用事务和互斥资格。未采用的新规则稿不供应正式规则编号。"
  def rule_creation_target(work, entry) do
    case rule_intent(entry) do
      {:new, category, root} ->
        NovelFoundation.ID.derived_uuid({:rule_creation_intent, category, work, root})

      _ ->
        nil
    end
  end

  defp rule_content(entry) do
    payload = entry["payload"] || %{}

    case rule_intent(entry) do
      nil ->
        {:unreadable, nil, nil, nil}

      intent ->
        hash = structured_hash(entry["artifact_id"], payload, %{"kind" => "original"}, nil)
        {:rule, nil, {intent, hash}, payload["revision_of"]}
    end
  end

  defp character_content(entry) do
    payload = entry["payload"] || %{}
    hash = structured_hash(entry["artifact_id"], payload, %{"kind" => "original"}, nil)

    case character_intent(entry) do
      nil -> {:unreadable, nil, nil, nil}
      intent -> {:character_profile, nil, {intent, hash}, payload["revision_of"]}
    end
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
          kind: :character_profile,
          target: {intent, _},
          revision: %{
            "artifact_ref" => ref,
            "original_hash" => original_hash,
            "source_session_id" => session,
            "source_turn_ref" => turn,
            "source_tool_result_ref" => call
          }
        },
        versions
      )
      when not is_nil(intent) and is_binary(original_hash) do
    case versions[ref] do
      %__MODULE__{
        kind: :character_profile,
        target: {^intent, ^original_hash},
        call: ^call,
        source: %Source{session: ^session, turn: ^turn}
      } ->
        ref

      _ ->
        nil
    end
  end

  def revision_parent(
        %__MODULE__{
          kind: :rule,
          target: {intent, _},
          revision: %{
            "artifact_ref" => ref,
            "original_hash" => original_hash,
            "source_session_id" => session,
            "source_turn_ref" => turn,
            "source_tool_result_ref" => call
          }
        },
        versions
      )
      when not is_nil(intent) and is_binary(original_hash) do
    case versions[ref] do
      %__MODULE__{
        kind: :rule,
        target: {^intent, ^original_hash},
        call: ^call,
        source: %Source{session: ^session, turn: ^turn}
      } ->
        ref

      _ ->
        nil
    end
  end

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
         {:ok, source_plan} <-
           if(is_nil(title),
             do: {:ok, previous},
             else: NovelDomain.ProseCreation.retitle(previous, title)
           ),
         true <- same_plan_or_retitle?(source_plan, target) do
      parent
    else
      _ -> nil
    end
  end

  def revision_parent(_, _), do: nil

  # Explicit source identity and source hash were already verified above. A title-only
  # revision can differ from the source plan exactly by the existing domain retitle
  # operation; no other target, working-design or structure changes are inferred.
  defp same_plan_or_retitle?(plan, plan), do: true

  defp same_plan_or_retitle?(previous, target) do
    title = NovelDomain.ProseCreation.new_chapter_title(target)
    old_title = NovelDomain.ProseCreation.new_chapter_title(previous)

    is_binary(title) and is_binary(old_title) and title != old_title and
      NovelDomain.ProseCreation.retitle(previous, title) == {:ok, target}
  end

  def description(version) do
    %{
      "artifact_ref" => ref(version),
      "title" => version.title,
      "source_delivered_at" => version.delivered
    }
    |> Map.reject(fn {_, v} -> is_nil(v) end)
  end
end
