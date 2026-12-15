defmodule NovelApplication.WorkServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.WorkService
  alias NovelPersistence.Repo

  setup do
    :ok = Sandbox.checkout(Repo)
    :ok
  end

  describe "work profile DTO (AU12)" do
    test "exposes top-level profile anchors for overview and model consumers" do
      {:ok, work} =
        WorkService.create(%{
          title: "立项 DTO",
          premise: "底层稽查员追查暗抽。",
          theme: "制度性掠夺",
          main_goal: "在收网前拿到主账",
          core_selling_point: "账单式赛博修仙",
          target_reader: "硬设定读者",
          tone_preference: "克制紧张",
          target_length: 120_000,
          planned_volumes: 2,
          serial_form: "连载"
        })

      assert work.premise == "底层稽查员追查暗抽。"
      assert work.theme == "制度性掠夺"
      assert work.main_goal == "在收网前拿到主账"
      assert work.core_selling_point == "账单式赛博修仙"
      assert work.target_reader == "硬设定读者"
      assert work.tone_preference == "克制紧张"
      assert work.target_length == 120_000
      assert work.planned_volumes == 2
      assert work.serial_form == "连载"
    end
  end

  describe "list/0" do
    test "empty initially, then newest-first after creates" do
      NovelPersistence.DataCase.hide_active_works!()
      assert WorkService.list() == []

      {:ok, a} = WorkService.create(%{title: "A"})
      Process.sleep(5)
      {:ok, b} = WorkService.create(%{title: "B"})

      assert WorkService.list() |> Enum.map(& &1.id) == [b.id, a.id]
    end
  end

  describe "create/1" do
    test "returns DTO and accepts only allow-listed attrs" do
      {:ok, work} =
        WorkService.create(%{
          title: "Cyber",
          genre: "scifi",
          # ignored — not in allow-list
          status: "ACCEPTED",
          unrelated: "noise"
        })

      assert work.title == "Cyber"
      assert work.genre == "scifi"
      # default came from schema, not from caller-provided "ACCEPTED"
      assert work.status == "TENTATIVE"
      refute Map.has_key?(work, :unrelated)
    end

    test "missing title surfaces changeset error" do
      assert {:error, %Ecto.Changeset{}} = WorkService.create(%{genre: "x"})
    end

    test "accepts string-keyed attrs (HTTP body shape)" do
      {:ok, work} = WorkService.create(%{"title" => "Str"})
      assert work.title == "Str"
    end

    test "trims title and exposes revision in DTO" do
      {:ok, work} = WorkService.create(%{"title" => "  灵源纪元  "})

      assert work.title == "灵源纪元"
      assert is_integer(work.revision)
    end
  end

  describe "ensure_initial/1" do
    test "creates the default unnamed work only when the active list is empty" do
      NovelPersistence.DataCase.hide_active_works!()
      assert WorkService.list() == []

      assert {:ok, first} = WorkService.ensure_initial(%{"title" => "未命名作品"})
      assert first.title == "未命名作品"
      assert WorkService.list() |> Enum.map(& &1.id) == [first.id]

      assert {:ok, second} = WorkService.ensure_initial(%{"title" => "另一个未命名作品"})
      assert second.id == first.id
      assert second.title == "未命名作品"
      assert WorkService.list() |> Enum.map(& &1.id) == [first.id]
    end
  end

  describe "get/1" do
    test "nil when missing" do
      assert WorkService.get(Ecto.UUID.generate()) == nil
    end

    test "returns DTO when present" do
      {:ok, w} = WorkService.create(%{title: "G"})
      assert WorkService.get(w.id).title == "G"
    end
  end

  describe "mark_opened/1" do
    test ":not_found for unknown id" do
      assert WorkService.mark_opened(Ecto.UUID.generate()) == :not_found
    end

    test "surfaces work first in subsequent list/0" do
      {:ok, a} = WorkService.create(%{title: "A"})
      Process.sleep(5)
      {:ok, b} = WorkService.create(%{title: "B"})
      assert WorkService.list() |> Enum.map(& &1.id) |> Enum.take(2) == [b.id, a.id]

      Process.sleep(5)
      {:ok, _} = WorkService.mark_opened(a.id)
      assert WorkService.list() |> Enum.map(& &1.id) |> Enum.take(2) == [a.id, b.id]
    end
  end

  describe "rename/2" do
    test "renames a work without changing id" do
      {:ok, work} = WorkService.create(%{title: "未命名作品"})

      assert {:ok, renamed} =
               WorkService.rename(work.id, %{
                 "title" => "  灵源纪元  ",
                 "revision" => work.revision
               })

      assert renamed.id == work.id
      assert renamed.title == "灵源纪元"
      assert renamed.revision == work.revision + 1
    end

    test "returns not_found and revision conflict explicitly" do
      assert WorkService.rename(Ecto.UUID.generate(), %{"title" => "不存在"}) == :not_found

      {:ok, work} = WorkService.create(%{title: "未命名作品"})

      assert WorkService.rename(work.id, %{"title" => "灵源纪元", "revision" => work.revision - 1}) ==
               {:error, :revision_conflict}
    end

    test "surfaces validation changeset for blank title" do
      {:ok, work} = WorkService.create(%{title: "未命名作品"})

      assert {:error, %Ecto.Changeset{}} =
               WorkService.rename(work.id, %{"title" => "   ", "revision" => work.revision})
    end
  end

  describe "discard/2" do
    test "marks a work discarded and hides it from list" do
      before_ids = WorkService.list() |> Enum.map(& &1.id)
      {:ok, work} = WorkService.create(%{title: "误建作品"})

      assert {:ok, discarded} = WorkService.discard(work.id, %{"revision" => work.revision})
      assert discarded.status == "DISCARDED"
      assert discarded.id == work.id
      assert WorkService.list() |> Enum.map(& &1.id) == before_ids
      assert WorkService.get(work.id).status == "DISCARDED"
    end

    test "returns not_found and revision conflict explicitly" do
      assert WorkService.discard(Ecto.UUID.generate()) == :not_found

      {:ok, work} = WorkService.create(%{title: "误建作品"})

      assert WorkService.discard(work.id, %{"revision" => work.revision - 1}) ==
               {:error, :revision_conflict}
    end
  end
end
