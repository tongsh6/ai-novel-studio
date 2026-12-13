defmodule NovelDomain.WorkDecisionSubject do
  @moduledoc "区分作者明确提到的人物称呼和已核实的档案身份。称呼只能用于发现，不能授权绑定同名人物。"

  @character "character"
  def character_kind, do: @character

  # 姓名可出现在同次发言的另一句。重复出现也只证明作者使用了这个称呼。
  def from_input(text, %{"person_name" => name} = choice)
      when map_size(choice) == 1 and is_binary(name) do
    name = String.trim(name)

    if name != "" and String.contains?(text, name),
      do: {:ok, %{"kind" => @character, "name" => name}},
      else: {:error, :missing_person_name}
  end

  def from_input(_, _), do: {:error, :invalid_subject}

  def linked(ref), do: %{"ref" => ref}

  def inherit(%{"kind" => @character, "name" => _} = subject), do: {:ok, subject}
  def inherit(%{"ref" => "character:" <> _} = subject), do: {:ok, subject}
  def inherit(_), do: {:error, :missing_person_name}
end
