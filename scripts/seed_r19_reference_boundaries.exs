# R19 partial and foreign-ref cases: reuse the exact R18 isolated long chapter.
# Only the separate test control work is added; no fabricated observations.
alias NovelApplication.WorkService
alias NovelPersistence.Repo
alias NovelPersistence.Schemas.{Character, Work}

registration = System.fetch_env!("B33_NATIVE_PREREGISTRATION") |> File.read!() |> Jason.decode!()
"partial-cross-work-v1" = registration["r19_ref_scope"]
fixture_path = "quality/acceptance/fixtures/tianlong-r19-boundaries.json"
bytes = File.read!(fixture_path)
digest = :crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)
%{"path" => ^fixture_path, "sha256" => ^digest} = registration["r19_boundary_fixture"]
%{"schema" => "tianlong-r19-boundaries/v1"} = fixture = Jason.decode!(bytes)
true = fixture["base"] == registration["work_fixture"]
true = fixture["long_fixture"] == registration["r18_long_fixture"]

Code.require_file("seed_r18_long_style.exs", __DIR__)

control = fixture["control"]
{:ok, other} = WorkService.create(%{"title" => control["title"]})
{:ok, _} = Repo.get!(Work, other.id) |> Work.adopt_changeset() |> Repo.update()

character =
  %Character{id: control["character"]["id"]}
  |> Character.changeset(Map.merge(control["character"], %{"work_id" => other.id}))
  |> Repo.insert!()

true =
  character.id == control["character"]["id"] and
    character.summary == control["character"]["summary"]

IO.puts("r19_boundary_fixture_sha256=#{digest}")
IO.puts("r19_control_work_id=#{other.id} r19_control_character_id=#{character.id}")
