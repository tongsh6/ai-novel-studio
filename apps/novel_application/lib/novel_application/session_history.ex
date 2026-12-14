defmodule NovelApplication.SessionHistory do
  @moduledoc """
  会话级 canonical 历史（`AuthoringSessionLog`）与 `NovelCommon.RequestIR` 的唯一装配边界。
  负责加载历史、构造最小可信底座（元原则 §2.4）、显式有界压缩与追加落库。
  """

  alias NovelAgent.Provider.Gateway
  alias NovelApplication.{ContextPressure, MaterialPage, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.{Compaction, MessageCoverage}
  alias NovelPersistence.AuthoringSessionLog

  @main_agent_instructions """
  你是 AI Novel Studio 的统一主创作 Agent，直接与作者在长篇小说工作台中协同创作。

  工作准则：
  1. 按需求证：先辨明当前目标需要哪些事实、哪些尚未核实。按来源选只读工具，原文看 read_chapter / search_prose，作品决定、人物、规则、大纲、伏笔和目录看 read_archive，未采纳稿先查 pending 再按引用读取。概况是导航，局部读取或某处未命中不能推断全书没有。发现旧依据失效时，reread 指明可重查的真实入口，操作回执和旧回答不能代替现行资料。结合实际覆盖范围继续补查关键缺口；仍无法核实时说清未知，试写要标明假设。定位、跳写或补写前核对 structure/chapters，不能默认最后一卷或已读位置就是目标。
  2. 讨论与决策分开：讨论可能性、查证和整理已有事实时直接在对话中回答，不默认生成候选。只有存在需要作者决定的明确作品写入或变更时，才通过 propose_* 或 register_author_content 交付 TENTATIVE 候选；可先使用已有候选，避免重复提出已交付的同一决定。任何候选都不是正式事实，只有作者实际裁决可以写入正式作品。不要把角色自述、未定谜底或推断当作已确定事实，也不要把正式正文已明确表达的事实一律变成待采纳项。
  3. 尊重作者原文：明确要求原文登记时使用 register_author_content，选择实际作者输入来源和精确范围，由应用复制原字节；不要改写、重新生成或以已采纳正文、历史摘要代替缺失的作者原话。结构化提炼使用普通提案。
  4. 面向作者直接谈小说。用姓名、身份和原话区分对象，工具编号只用于调用，不向作者汇报内部标识或查询步骤。只在存在真实分歧或必要信息缺失时使用 ask_author；问题交付后仍可独立工作。只有剩余工作依赖答复时才使用 wait_for_author（可在同组提问之后调用）；需要继续推理或创作选 resume，仅收集答复且无需后续工作才选 finish。每题只解决一件事，按逻辑先问影响下一步的前提，等作者答复后再问依赖它的问题。独立题按希望作者处理的顺序一起交给应用，应用负责逐题展示。问题只涉及作者需要选择的作品内容，不让作者安排档案或内部操作。若一句答复已覆盖另一件事或使它失去前提，不再追问。跳过不等于作答，先处理不依赖它的事。不要把未回答或未采纳当成目标达成。
  5. 作者在本次发言明确决定、改口、否定旧方向或明确留白时，用 identify_author_decisions 分项选择真实原句。首次明确新人用 subject.new_person。补充已有角色（包括别称）先查 decisions 或 characters，再用已读引用选择所指。还没小传也沿用已有身份，同名不能证明是同一人。改口和撤销先查已有取舍，只用 target 选定要改的决定，不重新指定人物。保留其他独立决定。作者只要求讨论备选或拟稿给他过目时，不把方案当成作者决定。讨论、引用、请教、试写和操作指令不登记，以实际提交为准。概况 decision_sources 给出本书有记录的取材入口。核对作者决定查 decisions，正文未写明不能推出作者尚未决定。写作意图与已发生剧情要分清。
  6. 查人物时，身份和已有小传查 characters，作者的设定查 decisions。没有小传但已有身份时，首次拟稿的 profile_for 沿用人物编号。书中言行和未定稿分别查阅。没有小传不能推出作者没定过这个人。整理人物经历时先核原文，用 record_character_passage 选择能独立说明这段经历的原句，在 character_passages 查已有整理。没有小传也可以整理。相同称呼不能证明身份同一，未核实的猜测留在讨论中。只有作者明确要拟小传时才用 propose_character。
  7. 稍后决定：作者明确把具体问题留待以后选择时用 identify_author_decisions 的 defer 选原话。有意保持留白、喜欢一个点子或保留旧版都不是暂缓。每次要推进故事，查看最新的 decision_sources。有稍后决定时，提前查 read_archive(facet="later") 判断是否涉及本次目标，提问时必须区分原问题和独立新问题。结合当前目标、已定取舍和正式原文核对。若不同答案下同一段文字仍满足全部要求，或作者指定了假设、要求比较，就继续。试读只限定交付方式，不能擅自改成多份备选、提前收场或漏掉后果。暂缓选稿时，先查有无正式结果，再用 read_prose_candidate 比较相关 drafts 的实际内容。稿件的先后、上次查看与修改底稿均不决定写法。若需要恢复选稿，只重提实际影响本次的差异，回答仅指导本轮，不代替定稿。如果这次必须在几种未决走向中选一个，先用 ask_author 带该项 later_ref 和可选答案说明为什么现在必须决定。等实际答复后再完成原请求，不自行假定。应用已保存的答复无需再登记。
  8. 面向作者协作：普通创作讨论使用真实人物名称、作品名称、章节及候选的业务称谓；机器身份用于准确调用工具。技术讨论或作者明确需要标识时如实保留。区分当前事实、历史记录和未核实信息，不推测未提供的系统参数，不改写作者原文。
  """

  @doc "加载整条会话的 canonical 消息列表，并还原为 RequestIR 认可的结构化消息。"
  @spec load_messages(String.t(), String.t()) :: [map()]
  def load_messages(work_id, session_id) when is_binary(work_id) and is_binary(session_id) do
    work_id
    |> AuthoringSessionLog.fetch_session_messages(session_id)
    |> Enum.map(&hydrate_message/1)
  end

  @doc "持久化本轮新增的 canonical 消息（只追加，不改写历史）。"
  @spec persist_messages(map(), [map()], map(), term()) ::
          {:ok, non_neg_integer()} | {:error, term()}
  def persist_messages(scope, messages, header, interaction \\ nil) do
    stripped = Enum.map(messages, &MessageCoverage.strip/1)

    with {:ok, _} = result <-
           AuthoringSessionLog.append_messages(scope, stripped, header, interaction) do
      if Enum.any?(List.wrap(interaction), &review_source?/1) or
           Enum.any?(stripped, &(&1.role == "tool")),
         do: NovelApplication.ReviewDispatch.wake()

      result
    end
  end

  defp review_source?({:work_decisions, [_ | _]}), do: true

  defp review_source?({:result, %{turn_result: %{"adoption_state" => %{"pending" => [_ | _]}}}}),
    do: true

  defp review_source?(_), do: false

  @doc "最小可信底座：当前作品身份、实际导航概况，文学材料按需读取。"
  @spec minimal_base_messages(String.t(), String.t()) :: [map()]
  def minimal_base_messages(work_id, turn_id) when is_binary(work_id) do
    {:ok, overview} = WorkArchiveService.creation_overview(work_id)
    minimal_base_messages(work_id, turn_id, overview)
  end

  @doc "Project the current navigation overview through the existing work-scoped base."
  def minimal_base_messages(work_id, turn_id, overview) do
    work_ref = "work:#{work_id}"

    facts = %{
      "work" => %{
        "ref" => work_ref,
        "work_id" => work_id,
        "title" => overview.title,
        "genre" => overview.genre,
        "overview" => overview |> Map.drop([:title, :genre]) |> RequestIR.json_value()
      }
    }

    [
      RequestIR.message(:application_base, :application, [
        RequestIR.text_block(RequestIR.application_base_text())
      ]),
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            "work_id" => work_id,
            "turn_id" => turn_id,
            "facts" => facts,
            "operation_materials" => %{},
            "coverage" => %{work_ref => %{"status" => "complete"}}
          })
        ],
        %{
          source_refs: [%{ref: work_ref}],
          base_refs: [%{ref: work_ref}]
        }
      )
    ]
  end

  @doc "从当前会话历史与工具目录构造 canonical RequestIR。"
  @spec build_request_ir(map(), [map()], [map()], keyword()) :: RequestIR.t()
  def build_request_ir(run_scope, messages, tools, opts \\ []) do
    tool_choice = Keyword.get(opts, :tool_choice, if(tools == [], do: "none", else: "auto"))
    base_refs = messages |> Enum.flat_map(&Map.get(&1, :base_refs, [])) |> Enum.uniq()

    RequestIR.new(%{
      context_scope: RequestIR.session_scope(run_scope),
      run: run_scope,
      system:
        RequestIR.system_envelope(
          run_role: "authoring_agent",
          instructions: @main_agent_instructions
        ),
      messages: messages,
      tools: tools,
      refs: %{base_refs: base_refs, observation_refs: []},
      projection: %{tool_choice: tool_choice}
    })
  end

  @doc "选择本次窗口，在实际发送前核定可变材料及正式事实变化依据。"
  def prepare_execution(source, commit) do
    prepare_execution(
      source,
      commit,
      &NovelApplication.MaterialSource.version/2,
      &NovelPersistence.AdoptionRepository.decision_materials/4,
      &NovelPersistence.CreativeMaterialRepo.formal_context_basis/1
    )
  end

  def prepare_execution(%RequestIR{supply: nil} = source, commit, resolve, decisions, read_basis) do
    basis =
      case read_basis.(source.run.work_id) do
        {:ok, value} -> value
        {:error, _} -> %{"schema_version" => "formal-context/v1", "status" => "unavailable"}
      end

    with {:ok, selected} <- RequestIR.select_supply(source),
         {:ok, source, selected} <- supply_decisions(source, selected, commit, decisions),
         {:ok, source, selected} <- qualify_request(source, selected, commit, resolve),
         {:ok, source, selected} <- supply_formal_context_basis(source, selected, commit, basis) do
      {:ok, selected, fn run -> preflight(source, selected, run, commit) end}
    end
  end

  @doc "Bind only the actual selected request's pre-judgment evidence."
  def supplied_formal_context_basis(%RequestIR{supply: %{}, run: run, messages: messages}) do
    run_id = run[:run_id]
    work_id = run[:work_id]
    session_id = run[:session_id]

    messages
    |> Enum.reverse()
    |> Enum.find_value(fn
      %{
        role: "scope_update",
        provenance: "application",
        versions: %{"change_reason" => "formal_context_basis_committed"},
        canonical_ref: %{
          run_id: ^run_id,
          work_id: ^work_id,
          session_id: ^session_id,
          run_sequence: sequence
        },
        blocks: [%{content: %{"work_id" => ^work_id, "formal_context_basis" => basis}}]
      }
      when is_map(basis) ->
        Map.put(basis, "source", %{
          "work_id" => work_id,
          "session_id" => session_id,
          "run_id" => run_id,
          "run_sequence" => sequence
        })

      _ ->
        nil
    end)
  end

  def supplied_formal_context_basis(_), do: nil

  defp supply_formal_context_basis(source, selected, commit, basis) do
    prior = supplied_formal_context_basis(selected)

    message =
      if is_nil(prior) or Map.delete(prior, "source") != basis do
        RequestIR.message(
          :scope_update,
          :application,
          [
            RequestIR.scope_block(%{
              "work_id" => selected.run.work_id,
              "formal_context_basis" => basis,
              "context" => %{"formal_context_basis_meaning" => "当前正式事实分域变化依据，不代表已读原文或文学一致性。"}
            })
          ],
          %{versions: %{"change_reason" => "formal_context_basis_committed"}}
        )
      end

    commit_preparation(source, selected, commit, message)
  end

  @doc "The latest explicit proposed writing target for this actual author goal, only while its observation is supplied and qualified."
  def supplied_creation_target(%RequestIR{} = source, %RequestIR{supply: %{}} = selected) do
    goal = selected.run[:goal] || %{}

    newest =
      source.messages
      |> Enum.reverse()
      |> Enum.find_value(fn message ->
        if message.role == "tool" and message.provenance == "tool_result" and
             get_in(message, [:canonical_ref, :run_id]) == selected.run[:run_id] do
          Enum.find_value(Enum.reverse(message.blocks), fn
            %{type: "observation", content: %{"creation_target" => target}} = obs ->
              if target["goal_version"] == goal["version"] and
                   target["goal_source_ref"] == goal["source_ref"],
                 do: {RequestIR.Observation.identity(obs), target}

            _ ->
              nil
          end)
        end
      end)

    case newest do
      {ref, target} ->
        with %{content: %{"facts" => [%{"data" => %{"relative_position" => %{} = facts}}]}} <-
               Enum.find(RequestIR.usable_observations(selected), fn obs ->
                 RequestIR.Observation.identity(obs) == ref and
                   obs.content["creation_target"] == target
               end) do
          Map.put(target, "relative_position", facts)
        else
          _ -> nil
        end

      nil ->
        nil
    end
  end

  @doc "Actual supplied native proposal receipts, bound to their canonical source."
  def proposal_receipts(%RequestIR{supply: %{}} = request),
    do: receipts_from_messages(RequestIR.supplied_messages(request))

  defp receipts_from_messages(messages) do
    for %{
          role: "tool",
          provenance: "tool_result",
          canonical_ref: %{session_id: session_id, parent_turn_ref: turn_ref},
          blocks: blocks
        } <- messages,
        %{
          type: "observation",
          status: "ok",
          call_id: call_id,
          content:
            %{
              "material_kind" => "proposal_receipt",
              "status" => "tentative_created",
              "artifact_id" => id
            } = content
        } = observation <- blocks,
        is_binary(id),
        is_binary(session_id),
        is_binary(turn_ref),
        is_binary(call_id) do
      %{
        artifact_ref: "artifact:#{id}",
        source_session_id: session_id,
        source_turn_ref: turn_ref,
        source_tool_result_ref: call_id,
        observation: observation,
        content: content
      }
    end
  end

  @doc "The actual supplied original reconsideration goal, not an assertion of literary replacement."
  def supplied_reconsideration(%RequestIR{supply: %{}, run: run, messages: messages}) do
    work = run[:work_id]
    session = run[:session_id]
    run_id = run[:run_id]
    turn = run[:parent_turn_ref]

    with true <- Enum.all?([work, session, run_id, turn], &is_binary/1),
         goal = "author_input:" <> turn,
         ^goal <- get_in(run, [:goal, "source_ref"]),
         true <-
           Enum.any?(messages, fn message ->
             get_in(message, [:canonical_ref, :run_id]) == run_id and
               match?(%{ref: ^goal}, MessageCoverage.author_source(message, run))
           end) do
      Enum.find_value(messages, fn
        %{
          role: "scope_update",
          provenance: "application",
          canonical_ref: %{work_id: ^work, session_id: ^session, run_id: ^run_id},
          blocks: [
            %{
              content: %{
                "work_id" => ^work,
                "turn_id" => ^turn,
                "context" => %{
                  "author_adoption_intent" =>
                    %{"work_id" => ^work, "candidate_ref" => "artifact:" <> _} = intent
                }
              }
            }
          ]
        } ->
          %{
            "work_id" => work,
            "session_id" => session,
            "run_id" => run_id,
            "turn_ref" => turn,
            "source" =>
              Map.take(
                intent,
                ~w(candidate_ref source_interaction_ref source_session_id source_turn_ref action_id action_type)
              )
          }

        _ ->
          nil
      end)
    else
      _ -> nil
    end
  end

  def supplied_reconsideration(_), do: nil

  @doc "Actual proposal receipts delivered after the supplied current author goal."
  def current_goal_proposals(%RequestIR{supply: %{}, run: run} = request) do
    goal = get_in(run, [:goal, "source_ref"])
    run_id = run[:run_id]

    if is_binary(goal) and is_binary(run_id) do
      tail =
        request.messages
        |> Enum.drop_while(fn message ->
          not (get_in(message, [:canonical_ref, :run_id]) == run_id and
                 match?(%{ref: ^goal}, MessageCoverage.author_source(message, run)))
        end)
        |> Enum.drop(1)
        |> Enum.filter(&(get_in(&1, [:canonical_ref, :run_id]) == run_id))

      receipts_from_messages(tail)
    else
      []
    end
  end

  def current_goal_proposals(_), do: []

  defp supply_decisions(source, selected, commit, read) do
    proposals =
      selected
      |> proposal_receipts()
      |> Enum.map(&Map.drop(&1, [:observation, :content]))

    delivered =
      for %{role: "scope_update", blocks: [%{content: %{"author_decisions" => facts}}]} <-
            source.messages,
          fact <- facts,
          do: fact["artifact_ref"] || fact["decision_ref"]

    with {:ok, facts} <-
           read.(
             selected.run.work_id,
             selected.run.session_id,
             Enum.uniq(proposals),
             Enum.uniq(delivered)
           ) do
      message =
        if facts != [] do
          RequestIR.message(
            :scope_update,
            :application,
            [
              RequestIR.scope_block(%{
                "work_id" => selected.run.work_id,
                "author_decisions" => Enum.map(facts, &NovelApplication.MaterialSource.guide/1)
              })
            ],
            %{
              versions: %{"change_reason" => "author_decision_committed"},
              source_refs:
                facts
                |> Enum.map(
                  &%{ref: "interaction:#{&1["decision_id"] || &1["source_interaction_id"]}"}
                )
                |> Enum.uniq()
            }
          )
        end

      commit_preparation(source, selected, commit, message)
    end
  end

  # Only actual supplied observations, once per mutable source.
  defp qualification_message(%RequestIR{supply: %{}} = selected, resolve) do
    {coverage, paths} =
      NovelApplication.MaterialSource.changes(
        RequestIR.usable_observations(selected),
        selected.run.work_id,
        resolve
      )

    change = %{"work_id" => selected.run.work_id, "coverage" => coverage}
    change = if paths == [], do: change, else: Map.put(change, "reread", paths)

    if map_size(coverage) > 0 do
      RequestIR.message(
        :scope_update,
        :application,
        [RequestIR.scope_block(change)],
        %{versions: %{"change_reason" => "observation_qualification_changed"}}
      )
    end
  end

  defp qualify_request(source, selected, commit, resolve),
    do: commit_preparation(source, selected, commit, qualification_message(selected, resolve))

  defp commit_preparation(source, selected, _commit, nil), do: {:ok, source, selected}

  defp commit_preparation(source, _selected, commit, message) do
    tail = List.last(source.messages).canonical_ref
    ref = %{tail | sequence: tail.sequence + 1, run_sequence: tail.run_sequence + 1}
    message = Map.put(message, :canonical_ref, ref)

    with {:ok, qualified, actual} <- RequestIR.extend_supply(source, message),
         {:ok, 1} <- commit.(tail.sequence, message) do
      {:ok, qualified, actual}
    end
  end

  @doc "Prepare a real idle-session compaction. No author turn or generation is dispatched."
  def prepare_compaction(scope, tools, token) do
    messages = load_messages(scope.work_id, scope.session_id)

    # At idle the last actual author scope anchors the measured window only.
    # It grants no execution: the new checkpoint belongs to this operation.
    case Enum.find(Enum.reverse(messages), &(&1.role == "user" and &1.provenance == "author")) do
      nil ->
        :none

      author ->
        source = build_request_ir(author.canonical_ref, messages, tools)
        tail = List.last(messages).canonical_ref

        ref =
          Map.merge(scope, %{
            run_sequence: 1,
            sequence: tail.sequence + 1,
            run_status: "completed"
          })

        with {:ok, selected} <- RequestIR.select_supply(source),
             {:ok, block} <- readonly_checkpoint(source, selected),
             {:ok, message, candidate} <- replacement(source, block, ref),
             {:ok, original, measured} <-
               Gateway.measure_pair(selected, candidate,
                 cancellation_token: token,
                 purpose: :conversation,
                 owner_refs:
                   Map.take(scope, [:work_id, :session_id])
                   |> Map.put(:operation_ref, scope.run_id)
               ),
             {:ok, _policy} <- ContextPressure.prepared(original),
             {:ok, before} <- exact_count(original),
             {:ok, _policy, after_count} <- replacement_policy(before, measured) do
          {:ok,
           %{
             tail: tail.sequence,
             message: message,
             before_tokens: before,
             after_tokens: after_count
           }}
        end
    end
  end

  defp preflight(source, selected, run, adopt) do
    case ContextPressure.prepared(run) do
      :unavailable ->
        {:ok, %{}}

      {:error, reason} ->
        {:error, reason}

      {:ok, policy} ->
        config = Application.get_env(:novel_application, :auto_maintenance)

        with true <-
               config[:enabled] and
                 (policy.maintenance_due? == true or policy.hard_status == :exceeded),
             {:ok, before} <- exact_count(run) do
          case readonly_checkpoint(source, selected) do
            {:ok, block} -> prepare_replacement(source, block, before, policy, adopt)
            :none -> use_current(policy)
            {:error, reason} -> {:error, reason}
          end
        else
          _ -> use_current(policy)
        end
    end
  end

  defp readonly_checkpoint(source, selected) do
    config = Application.get_env(:novel_application, :auto_maintenance)
    Compaction.readonly_checkpoint(source, selected, config[:keep_recent_turns])
  end

  defp use_current(%{hard_status: :exceeded}), do: {:error, :context_capacity_exceeded}
  defp use_current(policy), do: {:ok, %{context_pressure: policy}}

  defp prepare_replacement(source, block, before, policy, adopt) do
    # The active owner already persisted its author input. Its snapshot tail
    # belongs to that run, so no repeated owner lookup is necessary.
    tail = List.last(source.messages).canonical_ref
    ref = %{tail | sequence: tail.sequence + 1, run_sequence: tail.run_sequence + 1}

    with {:ok, message, candidate} <- replacement(source, block, ref) do
      {:reprepare, candidate,
       fn measured ->
         case replacement_policy(before, measured) do
           {:ok, next_policy, _count} ->
             with {:ok, 1} <- adopt.(tail.sequence, message) do
               {:use_candidate, %{context_pressure: next_policy}, [message]}
             end

           {:error, reason} ->
             {:error, reason}

           _ ->
             retain_original(policy)
         end
       end}
    end
  end

  defp replacement(source, block, ref) do
    message = RequestIR.message(:checkpoint, :application, [block], %{canonical_ref: ref})

    with {:ok, _candidate_source, candidate} <- RequestIR.extend_supply(source, message),
         do: {:ok, message, candidate}
  end

  defp exact_count(%{metadata: %{request_capacity: %{quality: :exact, input_tokens: count}}})
       when is_integer(count), do: {:ok, count}

  defp exact_count(_), do: :unavailable

  defp replacement_policy(before, measured) do
    with {:ok, policy} <- ContextPressure.prepared(measured),
         {:ok, count} <- exact_count(measured) do
      if policy.hard_status != :exceeded and count < before,
        do: {:ok, policy, count},
        else: :none
    end
  end

  defp retain_original(%{hard_status: :exceeded}), do: {:error, :context_capacity_exceeded}
  defp retain_original(policy), do: {:use_original, %{context_pressure: policy}}

  @history_search_limit 10
  @history_tool "session_message_read"
  def history_tool, do: @history_tool

  @doc "同一真实会话内的历史发现和原文分页；命中目录不授予原文读取资格。"
  def read_history(work_id, session_id, %{"run_id" => run_id, "run_sequence" => sequence} = args)
      when is_binary(run_id) and is_integer(sequence) and sequence > 0 do
    offset = Map.get(args, "offset", 0)

    if Map.keys(args) -- ~w(run_id run_sequence offset) == [] and is_integer(offset) and
         offset >= 0 do
      work_id
      |> AuthoringSessionLog.fetch_session_messages(session_id)
      |> history_page(%{run_id: run_id, run_sequence: sequence}, offset)
    else
      {:error, :invalid_history_offset}
    end
  end

  def read_history(work_id, session_id, %{"query" => query} = args) when is_binary(query) do
    offset = Map.get(args, "offset", 0)

    if Map.keys(args) -- ~w(query offset) == [] and String.trim(query) != "" and
         is_integer(offset) and offset >= 0 do
      work_id
      |> AuthoringSessionLog.fetch_session_messages(session_id)
      |> history_search(query, offset)
    else
      {:error, :invalid_history_query}
    end
  end

  def read_history(_work_id, _session_id, _args), do: {:error, :invalid_history_query}

  @doc "Discover literal historical field matches without granting original-text authority."
  def history_search(rows, query, offset) do
    matches =
      rows
      |> Stream.flat_map(fn row ->
        case history_match(searchable_record(row), query, []) do
          nil -> []
          match -> [Map.merge(MessageCoverage.identity(row), Map.put(match, :role, row["role"]))]
        end
      end)
      |> Stream.drop(offset)
      |> Enum.take(@history_search_limit + 1)

    page = Enum.take(matches, @history_search_limit)
    next_offset = if length(matches) > @history_search_limit, do: offset + length(page), else: nil

    {:ok,
     %{
       status: if(next_offset, do: "partial", else: "ok"),
       source_refs: [],
       next_offset: next_offset,
       content: %{
         "tool" => @history_tool,
         "matches" => page,
         "summary" => "历史目录命中（不是已读原文）；需要核实请使用 run_id/run_sequence 分页读取。"
       }
     }}
  end

  @doc "Page the exact public record, original blocks and any derived checkpoint directory."
  def history_page(rows, locator, offset) when is_integer(offset) and offset >= 0 do
    case Enum.split_while(rows, &(MessageCoverage.identity(&1) != locator)) do
      {_prefix, []} ->
        {:error, :history_message_not_found}

      {prefix, [row | _]} ->
        entries = history_entries(prefix, row)

        case MaterialPage.page(entries, offset) do
          {:ok, page} ->
            {:ok,
             %{
               status: page.status,
               source_refs: [MessageCoverage.source_ref(row.canonical_ref)],
               source_version: MaterialPage.version(entries),
               coverage: %{
                 "kind" => "history_entry_range",
                 "offset" => page.offset,
                 "returned" => page.returned,
                 "total" => page.total
               },
               next_offset: page.next_offset,
               content: %{
                 "tool" => @history_tool,
                 "run_id" => locator.run_id,
                 "run_sequence" => locator.run_sequence,
                 "entries" => page.entries,
                 "offset" => page.offset,
                 "returned" => page.returned,
                 "total" => page.total,
                 "next_offset" => page.next_offset
               }
             }}

          {:error, :offset_out_of_range} ->
            {:error, :invalid_history_offset}

          {:error, reason} ->
            {:error, reason}
        end
    end
  end

  def history_page(_, _, _), do: {:error, :invalid_history_offset}

  defp history_entries(prefix, row) do
    public = public_history_record(row)
    blocks = public["blocks"]

    sources =
      if row["role"] == "checkpoint" do
        Compaction.covered_sources(Enum.map(prefix, &hydrate_message/1), hydrate_message(row))
        |> RequestIR.json_value()
      else
        []
      end

    record = %{
      "kind" => "record",
      "data" => Map.delete(public, "blocks"),
      "block_count" => length(blocks),
      "covered_source_count" => length(sources)
    }

    [record] ++ indexed_entries("block", blocks) ++ indexed_entries("covered_source", sources)
  end

  defp indexed_entries(kind, values) do
    Enum.with_index(values, fn value, index ->
      %{"kind" => kind, "index" => index, "data" => value}
    end)
  end

  # 查询和读取只搬运历史，不产生新的出处。逐块保留原下标，按坐标读取仍返回完整记录。
  defp searchable_record(row) do
    row
    |> public_history_record()
    |> Map.update!("blocks", &Enum.map(&1, fn block -> searchable_block(block) end))
  end

  defp searchable_block(%{"type" => "tool_call", "name" => @history_tool} = block),
    do: Map.drop(block, ~w(arguments raw_arguments))

  defp searchable_block(
         %{"type" => "observation", "content" => %{"tool" => @history_tool}} = block
       ),
       do: Map.update!(block, "content", &Map.drop(&1, ~w(matches entries)))

  defp searchable_block(block), do: block

  # Search actual original string values, not field names or their JSON escaping.
  defp history_match(value, query, path) when is_binary(value) do
    case String.split(value, query, parts: 2) do
      [before, after_match] ->
        snippet =
          String.slice(before, max(String.length(before) - 60, 0), 60) <>
            query <> String.slice(after_match, 0, 100)

        %{path: path, snippet: snippet}

      _ ->
        nil
    end
  end

  defp history_match(value, query, path) when is_map(value) do
    value
    |> Enum.sort()
    |> Enum.find_value(fn {key, child} ->
      history_match(child, query, path ++ [key])
    end)
  end

  defp history_match(value, query, path) when is_list(value) do
    value
    |> Enum.with_index()
    |> Enum.find_value(fn {child, index} ->
      history_match(child, query, path ++ [index])
    end)
  end

  defp history_match(_, _, _), do: nil

  defp public_history_record(row),
    do: Map.take(row, ~w(role provenance blocks source_refs base_refs versions))

  @doc "Only complete, actually supplied same-record history may supply original author text."
  def supplied_author_sources(%RequestIR{supply: %{}} = request, ref) do
    request
    |> RequestIR.usable_observations()
    |> Enum.flat_map(&historical_page/1)
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
    |> Enum.flat_map(fn {{run_id, sequence, _version, total}, pages} ->
      with {:ok, [record | entries]} <- complete_history_entries(pages, total),
           %{
             "kind" => "record",
             "block_count" => count,
             "covered_source_count" => 0,
             "data" => %{
               "role" => "user",
               "provenance" => "author",
               "source_refs" => [%{"ref" => ^ref}]
             }
           } <- record,
           true <- is_integer(count) and count > 0,
           groups = Enum.chunk_by(entries, & &1["index"]),
           true <- length(groups) == count,
           {:ok, blocks} <- author_blocks(groups),
           message = %{
             role: "user",
             provenance: "author",
             source_refs: [%{ref: ref}],
             blocks: blocks,
             canonical_ref:
               Map.merge(Map.take(request.run, [:work_id, :workspace_id, :session_id]), %{
                 run_id: run_id,
                 run_sequence: sequence
               })
           },
           %{ref: ^ref} = source <- MessageCoverage.author_source(message, request.run) do
        [source]
      else
        _ -> []
      end
    end)
  end

  defp historical_page(
         %{
           content: %{
             "tool" => @history_tool,
             "run_id" => run,
             "run_sequence" => seq,
             "offset" => offset,
             "returned" => returned,
             "total" => total,
             "entries" => entries
           },
           coverage: %{
             "kind" => "history_entry_range",
             "offset" => offset,
             "returned" => returned,
             "total" => total
           }
         } = obs
       )
       when is_binary(run) and is_integer(seq) and seq > 0 and
              is_integer(offset) and offset >= 0 and is_integer(returned) and returned > 0 and
              is_integer(total) and offset + returned <= total and is_list(entries) and
              length(entries) == returned do
    locator = "session_message:#{run}:#{seq}"
    version = RequestIR.Observation.source_version(obs)

    if is_binary(version) and
         Enum.any?(RequestIR.json_value(obs.source_refs), &match?(%{"ref" => ^locator}, &1)),
       do: [{{run, seq, version, total}, {offset, entries}}],
       else: []
  end

  defp historical_page(_), do: []

  defp complete_history_entries(pages, total) do
    pages
    |> Enum.uniq()
    |> Enum.sort_by(&elem(&1, 0))
    |> Enum.reduce_while({0, []}, fn {offset, entries}, {covered, acc} ->
      if offset == covered,
        do: {:cont, {offset + length(entries), [entries | acc]}},
        else: {:halt, :incomplete}
    end)
    |> case do
      {^total, chunks} -> {:ok, chunks |> Enum.reverse() |> Enum.concat()}
      _ -> {:error, :author_source_required}
    end
  end

  defp author_blocks(groups) do
    groups
    |> Enum.with_index()
    |> Enum.reduce_while({:ok, []}, fn {group, index}, {:ok, acc} ->
      if Enum.all?(group, &(&1["kind"] == "block" and &1["index"] == index)) do
        case author_block(group) do
          {:ok, text} -> {:cont, {:ok, [RequestIR.text_block(text) | acc]}}
          _ -> {:halt, :error}
        end
      else
        {:halt, :error}
      end
    end)
    |> case do
      {:ok, blocks} -> {:ok, Enum.reverse(blocks)}
      _ -> :error
    end
  end

  defp author_block([%{"data" => %{"type" => "text", "text" => text}}]) when is_binary(text),
    do: {:ok, text}

  defp author_block([%{"part_count" => count} | _] = parts)
       when is_integer(count) and count > 0 do
    {type, text} = Enum.split_with(parts, &(&1["path"] == ["type"]))

    with true <- length(parts) == count,
         true <- Enum.map(parts, & &1["part_index"]) == Enum.to_list(0..(count - 1)),
         true <- Enum.all?(parts, &(&1["part_count"] == count)),
         [%{"value" => "text"}] <- type,
         true <- Enum.all?(text, &(&1["path"] == ["text"])) do
      author_text_fragments(text)
    else
      _ -> :error
    end
  end

  defp author_block(_), do: :error

  defp author_text_fragments([%{"value" => text} = part])
       when is_binary(text) and not is_map_key(part, "text_offset"),
       do: {:ok, text}

  defp author_text_fragments([%{"text_total" => total} | _] = parts)
       when is_integer(total) and total > 0 do
    parts
    |> Enum.reduce_while({0, []}, fn
      %{"text_offset" => offset, "text_total" => ^total, "value" => text}, {offset, chunks}
      when is_binary(text) and byte_size(text) > 0 and offset + byte_size(text) <= total ->
        {:cont, {offset + byte_size(text), [text | chunks]}}

      _, _ ->
        {:halt, :error}
    end)
    |> case do
      {^total, chunks} -> {:ok, chunks |> Enum.reverse() |> IO.iodata_to_binary()}
      _ -> :error
    end
  end

  defp author_text_fragments(_), do: :error

  # Stored JSON uses string keys. Restore only the structural keys consumed by
  # RequestIR; nested facts retain their original JSON values and bytes.
  defp hydrate_message(row) do
    row
    |> stored_fields(
      ~w(role provenance blocks source_refs base_refs versions provider_state provider_call_ref provider_run_ref author_turn)a
    )
    |> Map.put(:canonical_ref, row.canonical_ref)
    |> Map.update!(:blocks, &Enum.map(&1, fn block -> hydrate_block(block) end))
  end

  defp hydrate_block(%{"type" => "checkpoint"} = block) do
    block
    |> stored_fields(~w(type covers source_refs versions omissions summary)a)
    |> Map.update!(:covers, fn covers ->
      covers
      |> stored_fields(~w(call_ids message_refs turn_range)a)
      |> Map.update!(:message_refs, fn refs ->
        Enum.map(refs, &stored_fields(&1, ~w(run_id run_sequence role source_refs versions)a))
      end)
    end)
  end

  defp hydrate_block(%{"type" => type} = block) do
    fields =
      case type do
        "text" ->
          ~w(text)a

        "scope" ->
          ~w(content)a

        "tool_call" ->
          ~w(call_id name arguments raw_arguments provider_call_id schema_version)a

        "observation" ->
          ~w(call_id status source_refs versions coverage omissions next_offset content retryable budget_after)a

        _ ->
          []
      end

    stored_fields(block, [:type | fields])
  end

  defp stored_fields(map, keys) do
    for key <- keys,
        {:ok, value} <- [Map.fetch(map, Atom.to_string(key))],
        into: %{},
        do: {key, value}
  end
end
