defmodule NovelApplication.AuthorContentTool do
  @moduledoc "Register only explicit selections of real, actually supplied, committed author input."

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelDomain.AuthorLiteral
  alias NovelPersistence.InteractionRepo

  def spec do
    selector = %{
      "anyOf" => [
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
        },
        %{
          "type" => "object",
          "properties" => %{"quote" => %{"type" => "string", "minLength" => 1}},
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

    %{
      name: "register_author_content",
      schema_version: "register_author_content/v6",
      description:
        "登记真实作者原文，选择实际供应的 author_input:turn 来源（历史原文须完整读取）；source_fields 从原消息复制精确字节，不接受模型提交正文。whole=true、lines=[首行,末行]保留原换行、唯一quote、byte_range=[起,止)为UTF-8字节。正文body、人物name/role/summary/aliases、设定title/content/tags、概况字段由选择取得；aliases/tags为选择数组，局部正文items为各项原文选择数组。payload只给目标、结构、模式或分类元数据；replace_segments的items仅给operation与实际target_segment_refs，作者原文含分隔时选择明确replace_range，不改写作者字节。人物新建选择name，修订用真实revision引用；规则明确替代用实际replacement引用与完整原文content，保留原标题标签。提炼/改写走普通propose_*，不伪造原文，只生成待采纳候选。",
      input_schema: %{
        "type" => "object",
        "properties" => %{
          "artifact_type" => %{"type" => "string", "enum" => AuthorLiteral.artifact_types()},
          "author_content_source_ref" => %{"type" => "string"},
          "source_fields" => %{
            "type" => "object",
            "minProperties" => 1,
            "additionalProperties" => %{
              "anyOf" => [selector, %{"type" => "array", "items" => selector, "minItems" => 1}]
            }
          },
          "payload" => %{"type" => "object"}
        },
        "required" => ["artifact_type", "author_content_source_ref", "source_fields", "payload"],
        "additionalProperties" => false
      }
    }
  end

  defp range_schema(minimum),
    do: %{
      "type" => "array",
      "items" => %{"type" => "integer", "minimum" => minimum},
      "minItems" => 2,
      "maxItems" => 2
    }

  def prepare(args, %{work_id: work, session_id: session, actual_request: %RequestIR{} = request}) do
    with true <-
           (request.run[:work_id] == work and request.run[:session_id] == session) ||
             {:error, :author_source_required},
         {:ok, source} <- supplied_source(request, args["author_content_source_ref"]),
         "author_input:" <> turn <- source.ref,
         %{content: %{"text" => committed}} <-
           InteractionRepo.author_submission({work, session}, turn),
         {:ok, payload, proof} <- materialize(args, source, committed, work, session) do
      {:ok, payload, proof}
    else
      {:error, _} = error -> error
      _ -> {:error, :author_source_required}
    end
  end

  def prepare(_, _), do: {:error, :author_source_required}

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

    sources = (direct ++ historical_sources(request, ref)) |> Enum.uniq()

    case sources do
      [source] -> {:ok, source}
      _ -> {:error, :author_source_required}
    end
  end

  def supplied_source(_, _), do: {:error, :author_source_required}

  # Existing historical reads supply exact JSON pages. A directory hit, partial
  # page or checkpoint summary is not a complete author source. No extra read
  # or guessed source is performed here.
  defp historical_sources(request, ref) do
    request
    |> RequestIR.usable_observations()
    |> Enum.flat_map(fn obs ->
      case obs.content do
        %{
          "tool" => "session_message_read",
          "run_id" => run,
          "run_sequence" => seq,
          "offset" => offset,
          "total_chars" => total,
          "summary" => text
        }
        when is_binary(run) and is_integer(seq) and seq > 0 and is_integer(offset) and offset >= 0 and
               is_integer(total) and total > 0 and is_binary(text) ->
          locator = "session_message:#{run}:#{seq}"

          if Enum.any?(RequestIR.json_value(obs.source_refs), &match?(%{"ref" => ^locator}, &1)),
            do: [{{run, seq, total}, {offset, text}}],
            else: []

        _ ->
          []
      end
    end)
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
    |> Enum.flat_map(fn {{run, seq, total}, pages} ->
      with {:ok, text} <- complete_pages(pages, total),
           {:ok,
            %{
              "role" => "user",
              "provenance" => "author",
              "source_refs" => [%{"ref" => ^ref}],
              "blocks" => blocks
            }} <- Jason.decode(text),
           true <-
             is_list(blocks) and blocks != [] and
               Enum.all?(blocks, &match?(%{"type" => "text", "text" => t} when is_binary(t), &1)),
           message <- %{
             role: "user",
             provenance: "author",
             source_refs: [%{ref: ref}],
             blocks: Enum.map(blocks, &RequestIR.text_block(&1["text"])),
             canonical_ref:
               Map.merge(Map.take(request.run, [:work_id, :workspace_id, :session_id]), %{
                 run_id: run,
                 run_sequence: seq
               })
           },
           %{ref: ^ref} = source <- MessageCoverage.author_source(message, request.run) do
        [source]
      else
        _ -> []
      end
    end)
  end

  defp complete_pages(pages, total) do
    result =
      pages
      |> Enum.uniq()
      |> Enum.sort_by(&elem(&1, 0))
      |> Enum.reduce_while({0, []}, fn {offset, text}, {covered, chunks} ->
        next = offset + String.length(text)

        if offset == covered and next > offset and next <= total,
          do: {:cont, {next, [text | chunks]}},
          else: {:halt, :incomplete}
      end)

    case result do
      {^total, chunks} -> {:ok, chunks |> Enum.reverse() |> Enum.join()}
      _ -> {:error, :author_source_required}
    end
  end

  @doc "Exact submitted bytes, explicit selectors and the current target request form the source proof."
  def materialize(args, %{ref: ref, text: supplied}, committed, work, session) do
    with true <-
           (ref == args["author_content_source_ref"] and supplied == committed) ||
             {:error, :author_source_changed},
         true <-
           Map.keys(args) -- ~w(artifact_type author_content_source_ref source_fields payload) ==
             [] ||
             {:error, :invalid_author_selection},
         {:ok, payload, spans} <-
           AuthorLiteral.materialize(
             args["artifact_type"],
             args["payload"],
             args["source_fields"],
             committed
           ) do
      proof = %{
        "version" => 1,
        "ref" => ref,
        "work_id" => work,
        "session_id" => session,
        "message_hash" => AuthorLiteral.hash(committed),
        "spans" => spans
      }

      key =
        :erlang.term_to_binary({args["artifact_type"], proof, args["payload"]}, [:deterministic])
        |> AuthorLiteral.hash()

      {:ok, payload, Map.put(proof, "registration_key", key)}
    end
  end
end
