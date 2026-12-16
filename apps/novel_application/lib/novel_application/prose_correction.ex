defmodule NovelApplication.ProseCorrection do
  @moduledoc """
  交稿失败后只补声明中有误的参数。原件来自当前请求的闭合交换，
  合并后的输入只供执行，永不替换模型实际发出的调用。
  """
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.ProseText

  @choice ~w(request_confirmation after_answer)
  @edges ~w(after_chapter_ref before_chapter_ref)

  # 一侧已确定的相邻章间隙只允许补缺少的另一侧。新位置仍由目录用例复核。
  defp repairable(["target", field], %{"kind" => "between_chapters"} = target)
       when field in @edges do
    [other] = @edges -- [field]
    if not Map.has_key?(target, field) and ProseText.present?(target[other]), do: [field]
  end

  defp repairable(["used_materials" | _], _), do: ["used_materials"]
  defp repairable([key], _) when key in @choice, do: @choice
  defp repairable(_, _), do: nil

  defp fields(args, errors) do
    groups = Enum.map(errors, &repairable(&1["path"], args["target"]))
    if nil in groups, do: [], else: Enum.uniq(List.flatten(groups))
  end

  def feedback(
        %{
          name: "propose_prose",
          arguments: %{"purpose" => "deliver", "body" => body} = args,
          call_id: id
        },
        %{"errors" => errors} = content
      ) do
    if ProseText.present?(body) and fields(args, errors) != [] do
      ref = Observation.identity(%{type: "observation", call_id: id})

      Map.merge(content, %{
        "correction_ref" => ref,
        "summary" => "未交稿。用 propose_prose 的 correction_of 引用本回执，只补错误项，不重传正文。取材传完整选择。"
      })
    else
      content
    end
  end

  def feedback(_, content), do: content

  @doc "按明确引用衔接。仅成功或有新补正依据时消费前一次引用。"
  def pending(exchanges, %{"versions" => %{}, "source" => %{"run_sequence" => since}}) do
    Enum.reduce(exchanges, %{}, fn {seq, args, obs}, pending ->
      prior = args["correction_of"]
      ref = obs.content["correction_ref"]

      cond do
        seq <= since ->
          pending

        obs.status == "ok" ->
          Map.delete(pending, prior)

        obs.status == "unavailable" and ref == Observation.identity(obs) ->
          case restore(pending, args) do
            nil ->
              pending

            full ->
              pending
              |> Map.delete(prior)
              |> Map.put(ref, {full, fields(full, obs.content["errors"])})
          end

        true ->
          pending
      end
    end)
  end

  def pending(_, _), do: %{}

  def restore(pending, %{"correction_of" => ref} = patch) do
    with {original, _} <- Map.get(pending, ref) do
      {edges, updates} = Map.split(Map.delete(patch, "correction_of"), @edges)

      args =
        if updates["request_confirmation"] == false,
          do: Map.delete(original, "after_answer"),
          else: original

      args = Map.merge(args, updates)
      if edges == %{}, do: args, else: Map.update!(args, "target", &Map.merge(&1, edges))
    end
  end

  def restore(_, args), do: args

  @doc "普通交稿保留完整声明。仅有可核原稿时按引用列出可补字段。"
  def offer(spec, pending) when map_size(pending) == 0, do: spec

  def offer(spec, pending) do
    schema = spec.input_schema
    props = schema["properties"]
    reference = %{"type" => "string", "enum" => Map.keys(pending)}

    edges =
      for {_, {_, keys}} <- pending,
          k <- keys,
          k in @edges,
          into: %{},
          do: {k, %{"type" => "string", "minLength" => 1}}

    variants =
      for {ref, {_, keys}} <- pending do
        allowed = Map.take(Map.merge(props, edges), keys)

        %{
          "properties" =>
            Map.put(Map.new(allowed, fn {k, _} -> {k, %{}} end), "correction_of", %{
              "enum" => [ref]
            }),
          "required" => ["correction_of"],
          "minProperties" => 2,
          "additionalProperties" => false
        }
      end

    normal = Map.take(schema, ~w(required anyOf oneOf))

    normal =
      Map.merge(normal, %{
        "properties" => Map.new(props, fn {key, _} -> {key, %{}} end),
        "additionalProperties" => false
      })

    properties = props |> Map.merge(edges) |> Map.put("correction_of", reference)

    input = %{
      "type" => "object",
      "properties" => properties,
      "additionalProperties" => false,
      "anyOf" => [normal | variants]
    }

    %{
      spec
      | input_schema: input,
        description:
          spec.description <>
            "补正时只传 correction_of 和对应错误项。保留原稿、位置和其余选择，不附正文。"
    }
  end
end
