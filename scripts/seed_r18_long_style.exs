# Prospective R18 sample, pinned to its exact source material and existing base.
# All data is created only in the isolated test DB checked by TianlongFixture.
Code.require_file("lib/tianlong_fixture.exs", __DIR__)

%{work: work, session_id: session_id, chapter: chapter, style: style} =
  TianlongFixture.create_long!()

IO.puts(
  "[r18-long-style-seed] work_id=#{work.id} session_id=#{session_id} chapter_id=#{chapter.id} style_id=#{style.id}"
)
