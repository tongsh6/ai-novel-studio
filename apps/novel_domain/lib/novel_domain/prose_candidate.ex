defmodule NovelDomain.ProseCandidate do
  @moduledoc """
  A single persisted prose candidate contract for all current operations.
  The creation and revision components own their respective domain rules;
  this boundary identifies current, qualified plans that may be offered
  for an author decision. Historical payloads remain readable, not executable.
  """

  alias NovelDomain.{ProseCreation, ProseText}

  @version "prose-candidate/v3"

  def build(plan, material_basis) when is_map(plan) and is_list(material_basis) do
    candidate =
      plan
      |> Map.put("schema_version", @version)
      |> Map.put("material_basis", material_basis)

    if qualified?(candidate), do: {:ok, candidate}, else: {:error, :invalid_prose_candidate}
  end

  def qualified?(
        %{"schema_version" => @version, "material_basis" => basis, "mode" => mode} = candidate
      )
      when is_list(basis) do
    case mode do
      "create" ->
        ProseCreation.qualified_plan?(candidate)

      mode when mode in ["append", "replace_scope", "replace_segments", "format_only"] ->
        revision_plan?(candidate)

      _ ->
        false
    end
  end

  def qualified?(_), do: false

  @doc "A current single-body candidate is a text source, not an existing chapter."
  def revision_body(%{"body" => body, "mode" => mode} = payload)
      when is_binary(body) and mode in ["create", "append", "replace_scope"] do
    if qualified?(payload) and ProseText.present?(body),
      do: {:ok, body},
      else: {:error, :invalid_prose_candidate}
  end

  def revision_body(_), do: {:error, :candidate_revision_unavailable}

  def body_hash(body) when is_binary(body),
    do: :crypto.hash(:sha256, body) |> Base.encode16(case: :lower)

  @doc "沿原交付产生手改版本。新章改名不允许扩展到已有章节。"
  def edit(payload, %{"edited_content" => body} = input) do
    with {:ok, _} <- revision_body(payload),
         true <- ProseText.present?(body) do
      changed = Map.put(payload, "body", body)

      case Map.fetch(input, "edited_chapter_title") do
        {:ok, title} -> ProseCreation.retitle(changed, title)
        :error -> {:ok, changed}
      end
    else
      _ -> {:error, :adoption_edit_unavailable}
    end
  end

  @doc "正文相同而章名不同也是两个版本。结构化编码避免把标题拼进正文或改变选段偏移。"
  def edit_hash(%{"edited_chapter_title" => title, "edited_content" => body}) do
    body_hash(:erlang.term_to_binary({title, body}))
  end

  def edit_hash(%{"edited_content" => body}), do: body_hash(body)

  def version_hash(%{"payload" => %{"body" => body}} = entry) do
    edit_hash(Map.put(entry["edit_source"] || %{}, "edited_content", body))
  end

  defp revision_plan?(
         %{"chapter_id" => id, "base_hash" => hash, "observation_refs" => refs, "mode" => mode} =
           candidate
       )
       when is_binary(id) and is_binary(hash) and is_list(refs) and refs != [] do
    is_nil(candidate["structure"]) and
      Enum.all?(refs, &(is_binary(&1) and String.starts_with?(&1, "observation:"))) and
      case mode do
        "format_only" ->
          is_nil(candidate["body"]) and is_nil(candidate["items"]) and
            NovelDomain.ProseRevision.formatting_changes?(candidate["line_break_changes"]) and
            ProseText.present?(candidate["formatting_preview"]) and
            candidate["preview_hash"] == body_hash(candidate["formatting_preview"])

        "replace_segments" ->
          is_list(candidate["items"]) and candidate["items"] != [] and is_nil(candidate["body"]) and
            Enum.all?(candidate["items"], fn item ->
              is_map(item) and
                NovelDomain.ProseDocument.replacement_allowed?(
                  item["operation"],
                  item["before"],
                  item["body"]
                )
            end)

        _ ->
          ProseText.present?(candidate["body"]) and
            is_nil(candidate["items"])
      end
  end

  defp revision_plan?(_), do: false
end
