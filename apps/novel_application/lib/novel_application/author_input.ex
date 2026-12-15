defmodule NovelApplication.AuthorInput do
  @moduledoc "在本次实际请求与原会话提交之间核实作者输入。"
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelPersistence.InteractionRepo

  @goal_only "current_goal"
  def goal_only, do: @goal_only

  # 提取原话和登记取舍共用真实输入资格。试接一稿及中途查证只供本次问答。
  defp registration(%{"answer_scope" => @goal_only}), do: {:error, :current_goal_only}
  defp registration(_), do: :ok

  @doc "执行段可以更换。只继承当前创作要求及这个目标实际收到的答复，跨目标重新授权。"
  def for_goal?(data, run, answers, purpose \\ :registration) do
    with :ok <- registration(data),
         %{"agent_run_id" => id, "submission_id" => turn, "submission" => submission} <- data do
      current = run.goal["source_ref"] == "author_input:" <> turn

      case submission do
        %{"kind" => kind, "material" => material} when kind in ["start", "steer"] ->
          current and purpose == :decision and
            not NovelApplication.DraftDiscussion.consulting?(material)

        %{"kind" => kind} when kind in ["start", "steer"] ->
          current

        %{"kind" => "answer", "question_ref" => question, "expected_goal_version" => version} ->
          is_binary(question) and version == run.goal["version"] and
            (id == run.run_id or turn in answers)

        _ ->
          false
      end
    else
      _ -> false
    end
  end

  def committed(
        %{
          work_id: work,
          session_id: session,
          actual_request: %RequestIR{run: %{work_id: work, session_id: session}} = request
        },
        "author_input:" <> turn = ref
      ) do
    with {:ok, source} <- supplied_source(request, ref),
         %{content: %{"text" => committed}} = row <-
           InteractionRepo.author_submission({work, session}, turn),
         true <- source.text == committed || {:error, :author_source_changed},
         :ok <- registration(row.content) do
      {:ok, source, row}
    else
      {:error, _} = e -> e
      _ -> {:error, :author_source_required}
    end
  end

  def committed(_, _), do: {:error, :author_source_required}

  def selector_schema do
    %{
      "anyOf" =>
        [
          %{
            "type" => "object",
            "properties" => %{"whole" => %{"const" => true}},
            "required" => ["whole"],
            "additionalProperties" => false
          },
          %{
            "type" => "object",
            "properties" => %{"lines" => range_schema(1)},
            "required" => ["lines"],
            "additionalProperties" => false
          }
        ] ++ excerpt_schema()["anyOf"]
    }
  end

  @doc "一次只取明确的一处原文。重复引文可按出现次序或实际字节范围消歧。"
  def excerpt_schema do
    %{
      "anyOf" => [
        %{
          "type" => "object",
          "properties" => %{
            "quote" => %{"type" => "string", "minLength" => 1},
            "occurrence" => %{
              "type" => "integer",
              "minimum" => 1,
              "description" => "引文重复时选择第几次出现，从 1 开始，重叠也计入。"
            }
          },
          "required" => ["quote"],
          "additionalProperties" => false
        },
        %{
          "type" => "object",
          "properties" => %{"byte_range" => range_schema(0)},
          "required" => ["byte_range"],
          "additionalProperties" => false
        }
      ]
    }
  end

  defp range_schema(minimum),
    do: %{
      "type" => "array",
      "items" => %{"type" => "integer", "minimum" => minimum},
      "minItems" => 2,
      "maxItems" => 2
    }

  @doc "Use the actual selected RequestIR, never the full unsupplied session or an assistant quote."
  def supplied_source(
        %RequestIR{supply: %{}, context_scope: :session} = request,
        "author_input:" <> turn = ref
      )
      when turn != "" do
    direct =
      RequestIR.supplied_messages(request)
      |> Enum.flat_map(fn message ->
        case MessageCoverage.author_source(message, request.run) do
          %{ref: ^ref} = source -> [source]
          _ -> []
        end
      end)

    sources =
      (direct ++ NovelApplication.SessionHistory.supplied_author_sources(request, ref))
      |> Enum.uniq()

    case sources do
      [source] -> {:ok, source}
      _ -> {:error, :author_source_required}
    end
  end

  def supplied_source(_, _), do: {:error, :author_source_required}
end
