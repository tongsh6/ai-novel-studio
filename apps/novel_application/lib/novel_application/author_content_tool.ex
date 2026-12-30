defmodule NovelApplication.AuthorContentTool do
  @moduledoc "原文交付使用本次实际作者原话和具体业务去向，不开放模型自填原文或底层位置。"
  alias NovelApplication.{AuthorInput, VerbatimSource, VerbatimTarget}
  alias NovelCommon.{RequestIR, Contracts.ToolArgumentSchema}
  alias NovelDomain.AuthorLiteral

  @name "propose_verbatim_content"
  @doc "Capability template; only the actual request supplies source and target choices."
  def spec do
    %{
      name: @name,
      schema_version: "propose_verbatim_content/v1",
      description:
        "把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。\n作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。\n一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。",
      input_schema: %{"type" => "object", "additionalProperties" => false}
    }
  end

  def supply(spec, request, ordinary_prose, receipts, target, answers, materials) do
    sources = VerbatimSource.catalog(request, answers)

    targets =
      if map_size(sources.requests) > 0,
        do: VerbatimTarget.catalog(request, ordinary_prose, receipts, target, materials),
        else: %{}

    if map_size(sources.requests) > 0 and map_size(targets) > 0 do
      source_options = VerbatimSource.options(sources, request)
      target_choices = Enum.sort(targets)

      roots = %{
        "request_ref" => %{"enum" => Enum.sort(Map.keys(sources.requests))},
        "target" => %{
          "enum" => Enum.map(target_choices, &elem(&1, 0)),
          "description" =>
            Enum.map_join(target_choices, "\n", fn {key, t} -> key <> " " <> t.label end)
        },
        "source_fields" => %{"type" => "object", "minProperties" => 1},
        "narrative_role" => %{
          "enum" => NovelFoundation.Enums.NarrativeRole.values(),
          "description" => "仅作者明确指定叙事角色时选。未定省略。"
        }
      }

      many = map_size(sources.sources) > 1

      roots =
        if many,
          do:
            Map.put(roots, "author_content_source_ref", %{
              "enum" => Enum.sort(Map.keys(sources.sources))
            }),
          else: roots

      required =
        ~w(request_ref target source_fields) ++
          if(many, do: ["author_content_source_ref"], else: [])

      schema =
        object(roots, required)
        |> Map.put("oneOf", Enum.map(target_choices, &target_schema(&1, many)))

      labels =
        Enum.map_join(Enum.sort(sources.requests), "\n", fn {key, %{key: source}} ->
          key <> " → " <> source
        end)

      [
        %{
          spec
          | input_schema: schema,
            description:
              spec.description <>
                "\n本次委托引用（数据）:\n" <>
                labels <>
                "\n本次原文及片段引用（数据）:\n" <>
                source_options <>
                "\nref 选实际片段，end_ref 选同一原话连续末段，保留原分隔。quote 选唯一匹配原字，重句按实际邻文选择，不可整条收录委托。" <>
                if(many, do: "独立完整原文才可 whole=true。", else: "") <>
                "\n按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。"
        }
      ]
    else
      []
    end
  end

  defp target_schema({key, target}, whole?) do
    fields = Map.new(target.required ++ target.optional, &{&1, field_schema(&1, target, whole?)})

    schema = %{
      "properties" => %{
        "target" => %{"enum" => [key]},
        "source_fields" => object(fields, target.required) |> Map.put("minProperties", 1)
      }
    }

    if target.type == "character_seed",
      do: schema,
      else: Map.put(schema, "not", %{"required" => ["narrative_role"]})
  end

  defp field_schema("items", %{segments: segments}, whole?) do
    refs = Enum.flat_map(segments, &Enum.map(&1, fn v -> v["ref"] end)) |> Enum.uniq()
    text_refs = for run <- segments, %{"kind" => "text", "ref" => ref} <- run, do: ref

    range = %{
      "required" => ["operation"],
      "properties" => %{"operation" => %{"enum" => ["replace_range"]}}
    }

    variants =
      if text_refs == [],
        do: [range],
        else: [
          range,
          %{
            "properties" => %{
              "operation" => %{"enum" => ["replace_text"]},
              "ref" => %{"enum" => text_refs}
            },
            "not" => %{"required" => ["end_ref"]}
          }
        ]

    %{
      "type" => "array",
      "minItems" => 1,
      "items" =>
        object(
          %{
            "ref" => %{"enum" => refs},
            "end_ref" => %{"enum" => refs},
            "operation" => %{"enum" => ~w(replace_text replace_range)},
            "body" => selector(whole?)
          },
          ~w(ref body)
        )
        |> Map.put("oneOf", variants)
    }
  end

  defp field_schema(field, %{type: type}, whole?) do
    if AuthorLiteral.multiple_selectors?(type, field),
      do: %{"type" => "array", "minItems" => 1, "items" => selector(whole?)},
      else: selector(whole?)
  end

  defp selector(whole?) do
    string = %{"type" => "string", "minLength" => 1}

    %{
      "type" => "object",
      "oneOf" =>
        [
          object(%{"ref" => string, "end_ref" => string}, ["ref"]),
          object(%{"quote" => string}, ["quote"])
        ] ++ if(whole?, do: [object(%{"whole" => %{"enum" => [true]}}, ["whole"])], else: [])
    }
  end

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }

  def prepare(
        args,
        %{work_id: work, session_id: session, actual_request: %RequestIR{} = request} = context,
        ordinary_prose,
        receipts,
        actual_target
      ) do
    with :ok <-
           ToolArgumentSchema.validate(
             %{name: @name, arguments: args},
             RequestIR.Tools.tool_specs(request)
           ),
         catalog <- VerbatimSource.catalog(request, Map.get(context, :answer_refs, [])),
         targets <- VerbatimTarget.catalog(request, ordinary_prose, receipts, actual_target),
         target when is_map(target) <- targets[args["target"]],
         {:ok, source, instruction, whole?} <-
           VerbatimSource.resolve(catalog, args["request_ref"], args["author_content_source_ref"]),
         source <- VerbatimSource.recover(source, request),
         {:ok, fields, routing} <- fields(args["source_fields"], target, source, whole?),
         routing <-
           if(Map.has_key?(args, "narrative_role"),
             do: Map.put(routing, "narrative_role", args["narrative_role"]),
             else: routing
           ),
         {:ok, payload, proof} <-
           materialize(
             %{
               "artifact_type" => target.type,
               "author_content_source_ref" => source.input.ref,
               "source_fields" => fields,
               "payload" => routing
             },
             source.input,
             source.input.text,
             work,
             session
           ),
         proof <- Map.put(proof, "request", request_proof(instruction)),
         :ok <- separate_instruction(proof["request"], proof) do
      {:ok, target.type, payload, proof, target.materials}
    else
      {:error, reason} -> {:error, reason}
      _ -> {:error, :author_source_required}
    end
  end

  def prepare(_, _, _, _, _), do: {:error, :author_source_required}

  defp request_proof(input),
    do: %{
      "ref" => input.ref,
      "start_byte" => 0,
      "end_byte" => byte_size(input.text),
      "message_hash" => AuthorLiteral.hash(input.text)
    }

  defp separate_instruction(%{"ref" => ref} = request, %{"ref" => ref, "spans" => spans}) do
    if Enum.any?(
         spans,
         &(&1["start_byte"] <= request["start_byte"] and &1["end_byte"] >= request["end_byte"])
       ), do: {:error, :instruction_in_content}, else: :ok
  end

  defp separate_instruction(_, _), do: :ok

  defp fields(fields, target, source, whole?) do
    Enum.reduce_while(Enum.sort(fields), {:ok, %{}, target.payload}, fn {field, selected},
                                                                        {:ok, acc, routing} ->
      key = if field == "reader_blurb", do: "synopsis", else: field

      case select_field(field, selected, target, source, whole?) do
        {:ok, value, nil} ->
          {:cont, {:ok, Map.put(acc, key, value), routing}}

        {:ok, value, items} ->
          {:cont, {:ok, Map.put(acc, key, value), Map.put(routing, "items", items)}}

        {:error, _} = error ->
          {:halt, error}
      end
    end)
  end

  defp select_field("items", selections, %{segments: runs}, source, whole?) do
    selections
    |> Enum.reduce_while({:ok, [], []}, fn item, {:ok, bodies, metadata} ->
      with {:ok, refs} <- segment_refs(runs, item),
           {:ok, body} <- select(source, item["body"], whole?, "items.body") do
        {:cont,
         {:ok, bodies ++ [body],
          metadata ++
            [
              %{
                "operation" => Map.get(item, "operation", "replace_text"),
                "target_segment_refs" => refs
              }
            ]}}
      else
        {:error, _} = error -> {:halt, error}
      end
    end)
  end

  defp select_field(field, selections, %{type: type}, source, whole?) when is_list(selections) do
    if AuthorLiteral.multiple_selectors?(type, field) do
      Enum.reduce_while(selections, {:ok, [], nil}, fn selected, {:ok, acc, nil} ->
        case select(source, selected, whole?, field) do
          {:ok, internal} -> {:cont, {:ok, acc ++ [internal], nil}}
          error -> {:halt, error}
        end
      end)
    else
      {:error, :invalid_author_selection}
    end
  end

  defp select_field(field, selected, _, source, whole?) do
    with {:ok, internal} <- select(source, selected, whole?, field), do: {:ok, internal, nil}
  end

  defp select(source, selected, whole?, field) do
    case VerbatimSource.selector(source, selected, whole?) do
      {:error, {:ambiguous_author_selection, _}} ->
        {:error,
         {:ambiguous_author_selection, VerbatimSource.ambiguity(source, selected["quote"], field)}}

      result ->
        result
    end
  end

  defp segment_refs(runs, %{"ref" => _} = item) when not is_map_key(item, "operation"),
    do: segment_refs(runs, Map.put(item, "operation", "replace_text"))

  defp segment_refs(runs, %{"ref" => ref, "operation" => "replace_text"} = item) do
    if not Map.has_key?(item, "end_ref") and
         Enum.any?(List.flatten(runs), &(&1["ref"] == ref and &1["kind"] == "text")),
       do: {:ok, [ref]},
       else: {:error, :invalid_author_selection}
  end

  defp segment_refs(runs, %{"ref" => ref, "operation" => "replace_range"} = item) do
    last = Map.get(item, "end_ref", ref)

    matches =
      for run <- runs,
          refs = Enum.map(run, & &1["ref"]),
          start when is_integer(start) <- [Enum.find_index(refs, &(&1 == ref))],
          finish when is_integer(finish) and finish >= start <- [
            Enum.find_index(refs, &(&1 == last))
          ],
          do: Enum.slice(refs, start..finish)

    case Enum.uniq(matches) do
      [refs] -> {:ok, refs}
      _ -> {:error, :invalid_author_selection}
    end
  end

  defp segment_refs(_, _), do: {:error, :invalid_author_selection}

  @doc "Recheck actual final candidate bytes, after business preparation resolved the title and target."
  def verify_delivery(payload, proof, context) do
    with {:ok, input, _} <- AuthorInput.committed(context, proof["ref"]),
         spans <- Enum.map(proof["spans"], &final_span(&1, payload)),
         updated <- Map.put(proof, "spans", spans),
         :ok <- AuthorLiteral.verify(payload, input.text, updated) do
      {:ok, updated}
    end
  end

  defp final_span(%{"path" => ["target", "volume_title"]} = span, payload) do
    index =
      Enum.find_index(
        get_in(payload, ["structure", "operations"]) || [],
        fn op -> match?(%{"op" => "create_attach", "object_ref" => "volume:" <> _}, op) end
      )

    Map.put(span, "path", ["structure", "operations", index, "object", "title"])
  end

  defp final_span(%{"path" => ["target", key]} = span, _)
       when key in ~w(chapter_title scene_title),
       do: Map.put(span, "path", [key])

  defp final_span(span, _), do: span

  defp registration_target(%{"profile_for" => "new"} = target),
    do: Map.delete(target, "profile_for")

  defp registration_target(target), do: target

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
        :erlang.term_to_binary(
          {args["artifact_type"], proof, registration_target(args["payload"])},
          [:deterministic]
        )
        |> AuthorLiteral.hash()

      {:ok, payload, Map.put(proof, "registration_key", key)}
    end
  end
end
