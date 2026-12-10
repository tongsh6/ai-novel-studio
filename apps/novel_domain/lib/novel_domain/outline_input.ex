defmodule NovelDomain.OutlineInput do
  @moduledoc """
  大纲组合候选与规划节点共用的输入规范化：真实 ref、拟建身份分配及字段形状。
  只处理现有候选输入契约，不持有业务状态或结构规则。
  """
  def stored_keys(:stored), do: ["target_ref"]
  def stored_keys(_), do: []
  def new_id!(raw, prefix, :stored, path), do: ref_id!(raw["target_ref"], prefix, path)
  def new_id!(_raw, _prefix, {:new, allocate}, path), do: uuid!(allocate.(), path)

  def ref_id!(ref, prefix, path) do
    prefix = prefix <> ":"

    ensure!(
      is_binary(ref) and String.starts_with?(ref, prefix),
      :outline_target_unavailable,
      path
    )

    uuid!(String.replace_prefix(ref, prefix, ""), path)
  end

  defp uuid!(id, path) do
    ensure!(
      is_binary(id) and
        Regex.match?(~r/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/, id),
      :invalid_outline_identity,
      path
    )

    id
  end

  def scalar!(nil, _), do: nil
  def scalar!(value, path), do: text!(value, path)

  def text!(value, path) do
    ensure!(is_binary(value) and String.trim(value) != "", :invalid_outline_structure, path)
    value
  end

  def array!(list, path),
    do: ensure!(is_list(list) and list != [], :invalid_outline_structure, path)

  def keys!(map, allowed, path) do
    ensure!(is_map(map), :invalid_outline_structure, path)

    case Map.keys(map) -- allowed do
      [] -> :ok
      [k | _] -> fail!(:invalid_outline_structure, path <> "." <> to_string(k))
    end
  end

  def ensure!(value, code, path), do: if(value, do: :ok, else: fail!(code, path))
  def fail!(code, path), do: throw({:outline_error, code, path})
end
