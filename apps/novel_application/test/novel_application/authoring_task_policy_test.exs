defmodule NovelApplication.AuthoringTaskPolicyTest do
  use ExUnit.Case, async: true

  alias NovelApplication.AuthoringTaskPolicy
  alias NovelCommon.AuthorVisible.Display

  test "固定 System 定义具有确定性对象键序且保留真实目录值和列表顺序" do
    catalog = NovelApplication.ExplorationService.catalog()
    rendered = AuthoringTaskPolicy.judgment_definitions(catalog)
    [_, json] = String.split(rendered, "：\n", parts: 2)

    expected = %{
      capabilities:
        AuthoringTaskPolicy.operation_data(
          capabilities: AuthoringTaskPolicy.judgment_capabilities()
        ),
      exploration: catalog
    }

    assert Jason.decode!(json) == expected |> Jason.encode!() |> Jason.decode!()

    %Jason.OrderedObject{values: root} = Jason.decode!(json, objects: :ordered_objects)
    assert Enum.map(root, &elem(&1, 0)) == ["capabilities", "exploration"]

    for {_key, entries} <- root, %Jason.OrderedObject{values: fields} <- entries do
      keys = Enum.map(fields, &elem(&1, 0))
      assert keys == Enum.sort(keys)
    end

    # 请求端定义次序是输入语义的一部分；不能为稳定哈希重新排列工具数组。
    assert Jason.decode!(json)["exploration"] |> Enum.map(& &1["tool"]) ==
             Enum.map(catalog, & &1.tool)
  end

  test "能力目录补充已登记作者称谓并保留机器标识与既有效果" do
    assert [outline] = AuthoringTaskPolicy.operation_data(capabilities: ["plot_outline"])

    assert outline == %{
             name: "plot_outline",
             display_name: "大纲规划",
             effect_summary: "生成章节/卷纲候选，不冒充已存在章节的重编号或移动。",
             read_scopes: ["author_text", "plot_summary", "beat_list"],
             write_scopes: ["volume_plan", "chapter_outline", "plot_beat"],
             output_contract_ref: "tentative_artifact_v2",
             risk_class: :medium
           }

    refute "work_archive_read" in AuthoringTaskPolicy.judgment_capabilities()

    assert {:error, :unsupported_judgment_capabilities} =
             AuthoringTaskPolicy.validate_judgment_options(
               [capabilities: ["work_archive_read"]],
               []
             )
  end

  test "未登记 capability 称谓不借用其他 kind 或通用兜底名，也不产生许可" do
    assert Display.known?(:tool, "text_analysis")

    for name <- ["revise_adopted_content", "text_analysis", "make_magic", "大纲规划"] do
      assert [%{name: ^name} = entry] =
               AuthoringTaskPolicy.operation_data(capabilities: [name])

      refute Map.has_key?(entry, :display_name)
    end

    assert {:error, :unsupported_judgment_capabilities} =
             AuthoringTaskPolicy.validate_judgment_options([capabilities: ["make_magic"]], [])

    assert {:error, :unsupported_judgment_capabilities} =
             AuthoringTaskPolicy.validate_judgment_options([capabilities: ["大纲规划"]], [])
  end
end
