defmodule NovelApplication.ChapterIdentityResolutionTest do
  use ExUnit.Case, async: true

  alias NovelApplication.TurnExecutionService
  alias NovelDomain.DialogueContext

  @work "work-id"
  @id "11111111-1111-4111-8111-111111111111"
  @other "22222222-2222-4222-8222-222222222222"
  @ref "chapter:#{@id}"
  @entries [%{id: @id, seq: 1, title: "改名后的海港", work_id: @work}]

  defp resolve(action, entries \\ @entries) do
    TurnExecutionService.resolve_target_chapter_identity(
      action,
      nil,
      fn @work -> entries end,
      @work
    )
  end

  test "ref 是身份，旧标题只用于展示" do
    assert %{title: "改名后的海港", ref: @ref, status: :bound} =
             resolve(%{
               target_chapter: "旧海港",
               target_chapter_ref: @ref,
               authoring_intent: :continuation
             })
  end

  test "真实但不在当前目录的 ref 与跨作品 ref 均不回退标题" do
    action = %{target_chapter: "改名后的海港", target_chapter_ref: "chapter:#{@other}"}
    assert %{ref: nil, status: :not_found} = resolve(action)

    assert %{ref: nil, status: :not_found} =
             resolve(action, @entries ++ [%{id: @other, title: "改名后的海港", work_id: "other-work"}])
  end

  test "错误 ref 不是缺省 ref，即使 title 唯一也拒绝" do
    for ref <- ["chapter:invalid", "", "改名后的海港", 42] do
      assert %{ref: nil, status: :invalid_ref} =
               resolve(%{target_chapter: "改名后的海港", target_chapter_ref: ref})
    end
  end

  test "模型明确选定的唯一精确标题仅作机械绑定" do
    assert %{ref: @ref, status: :bound} = resolve(%{target_chapter: "改名后的海港"})
    assert %{ref: nil, status: :not_found} = resolve(%{target_chapter: "海港"})

    assert %{ref: nil, status: :ambiguous} =
             resolve(
               %{target_chapter: "改名后的海港"},
               @entries ++ [%{id: @other, title: "改名后的海港", seq: 2}]
             )
  end

  test "已配置读口失败不以旧 snapshot 冒充当前身份；非持久同作品结构快照可独立绑定" do
    context = %DialogueContext{work_id: @work, structured_chapters: @entries}
    action = %{target_chapter_ref: @ref}

    assert %{ref: nil, status: :unavailable} =
             TurnExecutionService.resolve_target_chapter_identity(
               action,
               context,
               fn _ -> raise "read failed" end,
               @work
             )

    assert %{ref: nil, status: :not_found} =
             TurnExecutionService.resolve_target_chapter_identity(
               action,
               context,
               fn _ -> [] end,
               @work
             )

    assert %{ref: @ref, status: :bound} =
             TurnExecutionService.resolve_target_chapter_identity(action, context, nil, @work)

    assert %{ref: nil, status: :unavailable} =
             TurnExecutionService.resolve_target_chapter_identity(
               action,
               context,
               nil,
               "other-work"
             )
  end

  test "无目标续写/改写缺失，不根据最近已写章补选；无目标首稿保留" do
    for intent <- [:continuation, :rewrite] do
      assert %{ref: nil, status: :not_found} = resolve(%{authoring_intent: intent})
    end

    assert %{ref: nil, status: :not_found} = resolve(%{requested_chapter_raw: "第二章"})
    assert %{ref: nil, status: :unbound} = resolve(%{authoring_intent: nil})
  end
end
