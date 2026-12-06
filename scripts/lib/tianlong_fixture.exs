# Test-only shared author baseline. Materialized through existing application boundaries.
defmodule TianlongFixture do
  alias NovelApplication.{
    MemoryManagementService,
    WorkArchiveService,
    WorkService,
    WorkSessionService
  }

  alias NovelPersistence.{ReadingProjectionRepo, Repo}
  alias NovelPersistence.Schemas.{Chapter, Character, Draft, Scene, Volume, Work}

  @path "quality/acceptance/fixtures/tianlong-v1.json"

  def load!(%{"id" => "tianlong-v1", "sha256" => expected} = identity)
      when map_size(identity) == 2 do
    bytes = File.read!(@path)
    ^expected = :crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)
    %{"id" => "tianlong-v1"} = data = Jason.decode!(bytes)
    data
  end

  def create!(data, opts \\ []) do
    approved = Path.expand(System.fetch_env!("NOVEL_DB_PATH"))
    database = Repo.config()[:database_path] |> to_string() |> Path.expand()

    data =
      case {Mix.env(), Keyword.get(opts, :development_title)} do
        {:test, nil} ->
          unless database == approved and
                   String.starts_with?(Path.basename(database), "ai_novel_studio_test") and
                   Repo.aggregate(Work, :count) == 0 do
            raise "Tianlong fixture requires an explicitly isolated, empty test DB"
          end

          data

        {:dev, "B94 验收：" <> _ = title} ->
          configured = Application.fetch_env!(:novel_persistence, :database_path)

          unless Application.get_env(:novel_persistence, :database_role) == :development and
                   database == approved and database == configured and
                   is_nil(Repo.get_by(Work, title: title)) do
            raise "development fixture requires the fixed dev database and a new dedicated work"
          end

          put_in(data, ["work", "title"], title)

        _ ->
          raise "Tianlong fixture requires an isolated test database or explicit development work"
      end

    {:ok, work} = WorkService.create(data["work"])
    {:ok, _} = Repo.get!(Work, work.id) |> Work.adopt_changeset() |> Repo.update()

    Enum.each(data["characters"], fn row ->
      %Character{}
      |> Character.changeset(Map.merge(row, %{"work_id" => work.id, "status" => "ACCEPTED"}))
      |> Repo.insert!()
    end)

    Enum.each(data["memories"], fn row ->
      {:ok, memory} =
        MemoryManagementService.create(
          work.id,
          Map.merge(row, %{"scope" => "WORK", "recallable" => true})
        )

      {:ok, confirmed} = MemoryManagementService.confirm(work.id, memory.id)

      true =
        confirmed.status == "CONFIRMED" and confirmed.recallable and
          confirmed.content == row["content"]
    end)

    profile = WorkArchiveService.profile(work.id)

    Enum.each(data["work"], fn {key, value} ->
      ^value = Map.fetch!(profile, String.to_existing_atom(key))
    end)

    actual_chars = WorkArchiveService.characters(work.id)
    true = length(actual_chars) == length(data["characters"])

    Enum.each(data["characters"], fn row ->
      [actual] = Enum.filter(actual_chars, &(&1.name == row["name"]))

      Enum.each(row, fn {key, value} ->
        ^value = Map.fetch!(actual, String.to_existing_atom(key))
      end)
    end)

    actual_memories = WorkArchiveService.rules(work.id) ++ WorkArchiveService.preferences(work.id)
    true = length(actual_memories) == length(data["memories"])

    true =
      Enum.sort(Enum.map(actual_memories, & &1.content)) ==
        Enum.sort(Enum.map(data["memories"], & &1["content"]))

    work
  end

  @doc "Materialize the frozen long-chapter sample through the same isolated fixture boundary."
  def create_long!(opts \\ []) do
    bytes = File.read!("quality/acceptance/fixtures/tianlong-r18-cp1.json")

    "abfbbb0c8cc2545895e09ebd7549b27f1a1b44062e6b483f5301a2e1a9093614" =
      :crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)

    %{"schema" => "tianlong-r18-cp1/v1"} = extension = Jason.decode!(bytes)
    base = load!(extension["base"])
    IO.puts("work_fixture_sha256=#{extension["base"]["sha256"]}")

    IO.puts(
      "r18_long_fixture_sha256=#{:crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)}"
    )

    {:ok, work} = Repo.transaction(fn -> create!(base, opts) end)

    {:ok, style} =
      MemoryManagementService.create(
        work.id,
        Map.merge(extension["style"], %{"scope" => "WORK", "recallable" => true})
      )

    {:ok, confirmed} = MemoryManagementService.confirm(work.id, style.id)
    true = confirmed.status == "CONFIRMED" and confirmed.content == extension["style"]["content"]

    {:ok, snapshot} = WorkSessionService.resume(work.id)
    session_id = snapshot.active_session.id
    volume = Repo.insert!(%Volume{work_id: work.id, title: "第一卷", seq: 1, status: "DRAFTING"})
    target = extension["chapter"]

    chapters =
      for row <- base["b33"]["chapters"] do
        spec = if row["seq"] == target["seq"], do: target, else: row

        chapter =
          %Chapter{}
          |> Chapter.changeset(%{
            work_id: work.id,
            volume_id: volume.id,
            seq: spec["seq"],
            title: spec["title"],
            summary: spec["summary"],
            plan_direction: spec["plan_direction"] || %{},
            status: if(spec["prose"], do: "DRAFTING", else: "PLANNED")
          })
          |> Repo.insert!()

        if is_binary(spec["prose"]) do
          scene =
            Repo.insert!(%Scene{work_id: work.id, chapter_id: chapter.id, title: "场景 1", seq: 1})

          Repo.insert!(%Draft{
            work_id: work.id,
            scene_id: scene.id,
            content: spec["prose"],
            status: "ACCEPTED",
            revision: 1
          })

          true =
            ReadingProjectionRepo.accepted_chapter_prose(work.id, "chapter:" <> chapter.id) ==
              spec["prose"]
        end

        chapter
      end

    [chapter] = Enum.filter(chapters, &(&1.seq == target["seq"]))
    true = String.length(target["prose"]) > 6000

    true =
      String.contains?(
        String.slice(target["prose"], 6000, String.length(target["prose"])),
        "东桥下第三块青石"
      )

    %{work: work, session_id: session_id, chapter: chapter, style: style}
  end
end
