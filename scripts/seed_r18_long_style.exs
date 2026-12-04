# Prospective R18 sample, pinned to its exact source material and existing base.
# All data is created only in the isolated test DB checked by TianlongFixture.
alias NovelApplication.{MemoryManagementService, WorkSessionService}
alias NovelPersistence.{ReadingProjectionRepo, Repo}
alias NovelPersistence.Schemas.{Chapter, Draft, Scene, Volume}

Code.require_file("lib/tianlong_fixture.exs", __DIR__)

bytes = File.read!("quality/acceptance/fixtures/tianlong-r18-cp1.json")

"abfbbb0c8cc2545895e09ebd7549b27f1a1b44062e6b483f5301a2e1a9093614" =
  :crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)

%{"schema" => "tianlong-r18-cp1/v1"} = extension = Jason.decode!(bytes)
base = TianlongFixture.load!(extension["base"])
IO.puts("work_fixture_sha256=#{extension["base"]["sha256"]}")
IO.puts("r18_long_fixture_sha256=#{:crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)}")
{:ok, work} = Repo.transaction(fn -> TianlongFixture.create!(base) end)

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

IO.puts(
  "[r18-long-style-seed] work_id=#{work.id} session_id=#{session_id} chapter_id=#{chapter.id} style_id=#{style.id}"
)
