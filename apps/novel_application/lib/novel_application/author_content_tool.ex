defmodule NovelApplication.AuthorContentTool do
  @moduledoc "Register only explicit selections of real, actually supplied, committed author input."

  alias NovelCommon.RequestIR
  alias NovelApplication.AuthorInput
  alias NovelDomain.AuthorLiteral

  def spec(setting_metadata) do
    selector = AuthorInput.selector_schema()

    %{
      name: "register_author_content",
      schema_version: "register_author_content/v8",
      description:
        "登记真实作者原文，选择实际供应的 author_input:turn 来源（历史原文须完整读取）；source_fields 从原消息复制精确字节，不接受模型提交正文。whole=true、lines=[首行,末行]保留原换行、唯一quote、byte_range=[起,止)为UTF-8字节。正文body、人物name/role/summary/aliases、设定title/content/tags、概况字段由选择取得；aliases/tags为选择数组，局部正文items为各项原文选择数组。payload只给目标、结构、模式或分类元数据；replace_segments的items仅给operation与实际target_segment_refs，作者原文含分隔时选择明确replace_range，不改写作者字节。人物新建选择name，修订用真实revision引用；新增设定须给出 payload.category，用途未定时先讨论。明确替换已有全书规则时，payload.replacement 选实际目标，source_fields.content 选择完整新原句，沿用原标题与标签。提炼/改写走普通propose_*，不伪造原文，只生成待采纳候选。",
      input_schema: %{
        "type" => "object",
        "properties" => %{
          "artifact_type" => %{"type" => "string", "enum" => AuthorLiteral.artifact_types()},
          "author_content_source_ref" => %{"type" => "string"},
          "source_fields" => %{
            "type" => "object",
            "description" =>
              "作品概况可选预计卷数 planned_volumes、目标篇幅 target_length（只选完整十进制数字，不含单位）、连载形态 serial_form。需要转换数量含义时用普通概况提案。",
            "minProperties" => 1,
            "additionalProperties" => %{
              "anyOf" => [selector, %{"type" => "array", "items" => selector, "minItems" => 1}]
            }
          },
          "payload" => %{"type" => "object", "properties" => setting_metadata}
        },
        "required" => ["artifact_type", "author_content_source_ref", "source_fields", "payload"],
        "additionalProperties" => false
      }
    }
  end

  def prepare(args, %{work_id: work, session_id: session, actual_request: %RequestIR{}} = context) do
    with {:ok, source, _row} <- AuthorInput.committed(context, args["author_content_source_ref"]),
         {:ok, payload, proof} <- materialize(args, source, source.text, work, session) do
      {:ok, payload, proof}
    else
      {:error, _} = error -> error
      _ -> {:error, :author_source_required}
    end
  end

  def prepare(_, _), do: {:error, :author_source_required}

  defdelegate supplied_source(request, ref), to: AuthorInput

  @doc "Exact submitted bytes, explicit selectors and the current target request form the source proof."
  def materialize(args, %{ref: ref, text: supplied}, committed, work, session) do
    with true <-
           (ref == args["author_content_source_ref"] and supplied == committed) ||
             {:error, :author_source_changed},
         true <-
           Map.keys(args) -- ~w(artifact_type author_content_source_ref source_fields payload) ==
             [] ||
             {:error, :invalid_author_registration_fields},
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
