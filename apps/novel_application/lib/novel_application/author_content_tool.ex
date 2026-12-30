defmodule NovelApplication.AuthorContentTool do
  @moduledoc "分别核实当前登记要求与原文来源。应用只复制已核实的作者字节。"

  alias NovelCommon.RequestIR
  alias NovelApplication.AuthorInput
  alias NovelDomain.{AuthorLiteral, AuthorSelection}

  def spec(setting_metadata) do
    selector = AuthorInput.selector_schema()

    %{
      name: "register_author_content",
      schema_version: "register_author_content/v12",
      description:
        "仅在作者明确要求原样登记作品内容时使用。registration_request 引用当前委托，author_content_source_ref 指向要复制的原文（历史原文须完整读取）。普通回答和创作取舍不自动产生稿件。source_fields 从原消息复制精确字节，不接受模型提交正文。whole=true、lines=[首行,末行]保留原换行、quote 选择原文，重复时加 occurrence 选第几处（从1开始），或用已知的 UTF-8 byte_range=[起,止)。正文body、人物name/role/summary/aliases、设定title/content/tags、概况字段由选择取得；人物aliases、设定tags与局部正文items为选择数组；作品概况tags是一段原文，保留作者的顺序和分隔。正文新章在 payload 用 mode=create 和 target 选择实际章位置，需先读目录（空书也读）；改已有章先读本章版本，沿本次提供的模式操作。payload只给目标、模式或分类元数据；replace_segments的items仅给operation与实际target_segment_refs，作者原文含分隔时选择明确replace_range，不改写作者字节。人物新建只在 source_fields 选择 name、role、summary、aliases 原文，payload 不填 mode；明确叙事角色在 payload 填 NarrativeRole 枚举（主角 PROTAGONIST），修订用真实 revision 引用；新增设定须给出 payload.category，用途未定时先讨论。明确替换已有全书规则时，payload.replacement 选实际目标，source_fields.content 选择完整新原句，沿用原标题与标签。提炼/改写走普通propose_*，不伪造原文，只交付供作者阅读的稿件，正式写入仍核实作者明确授权。",
      input_schema: %{
        "type" => "object",
        "properties" => %{
          "registration_request" => %{
            "type" => "object",
            "additionalProperties" => false,
            "description" => "当前作者要求把文字原样登记为作品内容的指令。材料出处和登记要求可以来自两条不同消息。",
            "properties" => %{
              "source_ref" => %{
                "type" => "string",
                "description" => "当前创作要求或该目标中作者亲自填写答复的 author_input: 来源。"
              },
              "quote" => %{"type" => "string", "description" => "逐字摘录明确的登记要求，不能用名称或内容本身代替。"}
            },
            "required" => ~w(source_ref quote)
          },
          "artifact_type" => %{"type" => "string", "enum" => AuthorLiteral.artifact_types()},
          "author_content_source_ref" => %{"type" => "string"},
          "source_fields" => %{
            "type" => "object",
            "description" =>
              "作品概况可选预计卷数 planned_volumes、目标篇幅 target_length（只选完整十进制数字，不含单位）、连载形态 serial_form。需要转换数量含义时用普通概况提案。"
          },
          "payload" => %{"type" => "object"}
        },
        "required" =>
          ~w(registration_request artifact_type author_content_source_ref source_fields payload),
        "additionalProperties" => false,
        "oneOf" =>
          Enum.map(
            AuthorLiteral.artifact_types(),
            &registration_schema(&1, selector, setting_metadata)
          )
      }
    }
  end

  @doc "Only offer the live registration entry when the current actual author source is qualified."
  def supply(spec, request, ordinary_prose, answers) do
    catalog = NovelApplication.VerbatimSource.catalog(request, answers)

    if map_size(catalog.requests) > 0 do
      request_refs = catalog.requests |> Map.values() |> Enum.map(& &1.input.ref) |> Enum.sort()
      source_refs = catalog.sources |> Map.values() |> Enum.map(& &1.input.ref) |> Enum.sort()

      spec =
        spec
        |> put_in(
          [
            :input_schema,
            "properties",
            "registration_request",
            "properties",
            "source_ref",
            "enum"
          ],
          request_refs
        )
        |> put_in([:input_schema, "properties", "author_content_source_ref", "enum"], source_refs)

      [NovelApplication.ProseInput.supply_literal(spec, ordinary_prose)]
    else
      []
    end
  end

  defp registration_schema(type, selector, setting_metadata) do
    {fields, routing} = AuthorLiteral.fields(type)

    source_fields =
      Map.new(fields, fn field ->
        value =
          if AuthorLiteral.multiple_selectors?(type, field),
            do: %{"type" => "array", "items" => selector, "minItems" => 1},
            else: selector

        {field, value}
      end)

    payload_schema = %{
      "type" => "object",
      "properties" => Map.new(routing, &{&1, routing_schema(&1, setting_metadata)}),
      "additionalProperties" => false
    }

    payload_schema =
      if type == "prose_fragment",
        do: Map.put(payload_schema, "required", ["mode"]),
        else: payload_schema

    %{
      "properties" => %{
        "artifact_type" => %{"enum" => [type]},
        "source_fields" => %{
          "type" => "object",
          "properties" => source_fields,
          "minProperties" => 1,
          "additionalProperties" => false
        },
        "payload" => payload_schema
      }
    }
  end

  defp routing_schema("revision", _),
    do: NovelApplication.CreativeMaterialBasis.target_schema("实际 characters 观察供应的人物引用")

  defp routing_schema("narrative_role", _),
    do: %{"enum" => NovelFoundation.Enums.NarrativeRole.values() ++ [nil]}

  defp routing_schema("mode", _),
    do: %{"type" => "string", "enum" => ~w(create append replace_scope replace_segments)}

  defp routing_schema("target", _),
    do:
      NovelApplication.ProseInput.creation_target_schema(
        NovelDomain.ProseCreation.target_fields()
      )

  defp routing_schema("items", _) do
    %{
      "type" => "array",
      "minItems" => 1,
      "items" => %{
        "type" => "object",
        "properties" => %{
          "operation" => %{"enum" => NovelDomain.ProseDocument.operations()},
          "target_segment_refs" => %{
            "type" => "array",
            "items" => %{"type" => "string"},
            "minItems" => 1
          }
        },
        "required" => ~w(operation target_segment_refs),
        "additionalProperties" => false
      }
    }
  end

  defp routing_schema(field, setting_metadata) when field in ~w(category replacement),
    do: Map.fetch!(setting_metadata, field)

  defp routing_schema(field, _)
       when field in ~w(chapter_id base_hash),
       do: %{"type" => "string", "minLength" => 1}

  def prepare(args, %{work_id: work, session_id: session, actual_request: %RequestIR{}} = context) do
    {instruction, selection} = Map.pop(args, "registration_request")

    with {:ok, source, row} <-
           AuthorInput.committed(context, selection["author_content_source_ref"]),
         {:ok, request} <- registration_request(instruction, context, source, row),
         {:ok, payload, proof} <- materialize(selection, source, source.text, work, session),
         :ok <- separate_instruction(request, proof) do
      {:ok, payload, Map.put(proof, "request", request)}
    else
      {:error, _} = error -> error
      _ -> {:error, :author_source_required}
    end
  end

  def prepare(_, _), do: {:error, :author_source_required}

  # 允许在指令中直接指定内容，但字段不能包含整条登记指令。
  defp separate_instruction(%{"ref" => ref} = request, %{"ref" => ref, "spans" => spans}) do
    if Enum.any?(
         spans,
         &(&1["start_byte"] <= request["start_byte"] and &1["end_byte"] >= request["end_byte"])
       ), do: {:error, :instruction_in_content}, else: :ok
  end

  defp separate_instruction(_, _), do: :ok

  # 本轮的指令不改变原稿身份。同一份原文再次要求登记，仍沿原有登记键去重。
  defp registration_request(%{"source_ref" => ref, "quote" => quote}, context, source, row) do
    instruction =
      if source.ref == ref, do: {:ok, source, row}, else: AuthorInput.committed(context, ref)

    with {:ok, input, %{content: data}} <- instruction,
         true <-
           AuthorInput.for_goal?(
             data,
             context.actual_request.run,
             Map.get(context, :answer_refs, [])
           ),
         nil <- data["candidate_ref"],
         {:ok, _, span} <- AuthorSelection.excerpt(input.text, %{"quote" => quote}) do
      {:ok,
       Map.merge(Map.drop(span, ["path"]), %{
         "ref" => ref,
         "message_hash" => AuthorLiteral.hash(input.text)
       })}
    else
      _ -> {:error, :registration_request_required}
    end
  end

  defp registration_request(_, _, _, _), do: {:error, :registration_request_required}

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
