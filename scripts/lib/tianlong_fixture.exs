# Test-only shared author baseline. Materialized through existing application boundaries.
defmodule TianlongFixture do
  alias NovelApplication.{MemoryManagementService, WorkArchiveService, WorkService}
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{Character, Work}

  @path "quality/acceptance/fixtures/tianlong-v1.json"

  def load!(%{"id" => "tianlong-v1", "sha256" => expected} = identity)
      when map_size(identity) == 2 do
    bytes = File.read!(@path)
    ^expected = :crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)
    %{"id" => "tianlong-v1"} = data = Jason.decode!(bytes)
    data
  end

  def create!(data) do
    dir = Path.expand(System.fetch_env!("NOVEL_TEST_DB_DIR"))
    database = Repo.config()[:database] |> to_string() |> Path.expand()

    unless Mix.env() == :test and Path.dirname(database) == dir and
             String.starts_with?(Path.basename(database), "ai_novel_studio_test") and
             Repo.aggregate(Work, :count) == 0 do
      raise "Tianlong fixture requires an explicitly isolated, empty test DB"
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
end
