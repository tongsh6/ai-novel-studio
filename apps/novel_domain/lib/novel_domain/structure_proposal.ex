defmodule NovelDomain.StructureProposal do
  @moduledoc """
  组合已确认的三层结构操作，持久化可重放的候选。模型不分配 ID、版本或事实。
  现 WorkStructure 承担全部实际结构不变量；本模块只拥有提案身份与必要基线。
  """

  alias NovelDomain.{DeliveredFieldEdit, WorkStructure}
  alias NovelFoundation.ID

  @version "structure-candidate/v1"
  @kinds ~w(volume chapter scene)a
  @owners %{volume: :work, chapter: :volume, scene: :chapter}
  @objects %{volume: :volumes, chapter: :chapters, scene: :scenes}
  @operations ~w(reserve attach create_attach detach move_slot move_attachment swap_attachments remove_slot rename_object)

  def candidate_version, do: @version

  def candidate?(%{
        "schema_version" => @version,
        "work_id" => id,
        "operations" => ops,
        "basis" => basis
      })
      when is_binary(id) and is_list(ops) and ops != [] and is_list(basis), do: true

  def candidate?(_), do: false

  def qualified_candidate?(payload, use_case \\ :archive)

  def qualified_candidate?(payload, :prose_creation) do
    qualified_candidate?(payload, :archive) or
      (candidate?(payload) and payload["basis"] != [] and
         application_chapter_basis?(payload) and
         Enum.all?(payload["operations"], &(&1["op"] in ["reserve", "create_attach"])))
  end

  def qualified_candidate?(payload, :archive) do
    candidate?(payload) and payload["basis"] != [] and
      Enum.all?(payload["basis"], fn
        %{"observation_refs" => refs} when is_list(refs) and refs != [] ->
          Enum.all?(refs, &(is_binary(&1) and String.starts_with?(&1, "observation:")))

        _ ->
          false
      end)
  end

  # The application owns this basis only for internally composed first prose.
  # It is not an archive observation or qualification for independent structure edits.
  defp application_chapter_basis?(%{
         "basis_source" => %{
           "kind" => "application_chapter_target",
           "work_id" => work,
           "run_id" => run,
           "goal_source_ref" => source,
           "goal_version" => version
         },
         "work_id" => work
       }) do
    is_binary(run) and run != "" and is_binary(source) and source != "" and
      is_integer(version) and version > 0
  end

  defp application_chapter_basis?(_), do: false

  @doc "The same closed input contract drives normalization and the provider schema."
  def operation_fields do
    %{
      "reserve" => {~w(kind owner_ref position), ~w(as)},
      "attach" => {~w(slot_ref object_ref), []},
      "create_attach" => {~w(kind slot_ref object), ~w(as)},
      "detach" => {~w(slot_ref), []},
      "move_slot" => {~w(slot_ref owner_ref position), []},
      "move_attachment" => {~w(source_slot_ref target_slot_ref), []},
      "swap_attachments" => {~w(first_slot_ref second_slot_ref), []},
      "remove_slot" => {~w(slot_ref), []},
      "rename_object" => {~w(object_ref title), []}
    }
  end

  def prepare(state, args, allocate \\ &ID.uuid/0) do
    with :ok <- WorkStructure.validate(state),
         :ok <- keys(args, ["operations"], ["title"]),
         true <-
           (not Map.has_key?(args, "title") or text?(args["title"])) ||
             {:error, :invalid_structure_input},
         {:ok, ops, normalized, locals} <-
           normalize(args["operations"], {:new, allocate}, state.work_id),
         {:ok, plan} <- compute(state, ops),
         basis <- basis(state, ops),
         prospective <- effect(state, plan),
         payload <-
           %{
             "schema_version" => @version,
             "work_id" => state.work_id,
             "operations" => normalized,
             "basis" => basis,
             "preview" => prospective.preview,
             "structure_changes" => prospective.structure_changes,
             "created_objects" => prospective.created_objects,
             "updated_objects" => prospective.updated_objects
           }
           |> Map.merge(Map.take(args, ["title"])) do
      if plan.slot_changes == [] and plan.created_objects == [] and plan.updated_objects == [] do
        {:ok, :no_change}
      else
        {:ok, Map.merge(plan, %{payload: payload, local_refs: locals})}
      end
    end
  end

  @doc "Recompute against current canon, never allocate again or resolve by position number."
  def replay(state, payload) do
    with true <- candidate?(payload) || {:error, :invalid_structure_candidate},
         true <- payload["work_id"] == state.work_id || {:error, :structure_scope_mismatch},
         :ok <- WorkStructure.validate(state),
         {:ok, ops, normalized, _locals} <-
           normalize(payload["operations"], :stored, state.work_id),
         true <- normalized == payload["operations"] || {:error, :invalid_structure_candidate},
         true <- Enum.all?(payload["basis"], &is_map/1) || {:error, :invalid_structure_candidate},
         true <-
           basis(state, ops) == Enum.map(payload["basis"], &Map.drop(&1, ["observation_refs"])) ||
             {:error, :structure_basis_stale},
         {:ok, plan} <- compute(state, ops) do
      {:ok, Map.merge(plan, %{operations: ops, bindings: bindings(state, ops)})}
    else
      false -> {:error, :invalid_structure_candidate}
      {:error, _} = error -> error
    end
  end

  @doc "Only the offered titles and positions; object and slot identities are not editable."
  def editable_fields(payload) do
    if qualified_candidate?(payload) do
      payload["operations"]
      |> Enum.with_index()
      |> Enum.flat_map(fn {operation, index} ->
        path = ["operations", index]
        label = "目录变更 #{index + 1}"

        case operation do
          %{"op" => "create_attach", "object" => %{"title" => _}} ->
            [DeliveredFieldEdit.field(payload, path ++ ["object", "title"], label <> " · 标题")]

          %{"op" => "rename_object", "title" => _} ->
            [DeliveredFieldEdit.field(payload, path ++ ["title"], label <> " · 新标题")]

          %{"position" => %{"kind" => kind}} when kind in ["first", "last", "before", "after"] ->
            choices =
              if kind in ["first", "last"],
                do: [
                  %{"value" => "first", "label" => "最前"},
                  %{"value" => "last", "label" => "最后"}
                ],
                else: [
                  %{"value" => "before", "label" => "该位置之前"},
                  %{"value" => "after", "label" => "该位置之后"}
                ]

            [
              DeliveredFieldEdit.field(payload, path ++ ["position", "kind"], label <> " · 位置",
                choices: choices
              )
            ]

          _ ->
            []
        end
      end)
    else
      []
    end
  end

  def edit_fields(state, payload, edits) do
    with true <- qualified_candidate?(payload) || {:error, :invalid_structure_candidate},
         {:ok, _} <- replay(state, payload),
         {:ok, edited} <- DeliveredFieldEdit.apply(payload, editable_fields(payload), edits) do
      refresh_edited(state, edited)
    end
  end

  @doc false
  def refresh_edited(state, payload) do
    with {:ok, plan} <- replay(state, payload) do
      effect = effect(state, plan)

      {:ok,
       Map.merge(payload, %{
         "preview" => effect.preview,
         "structure_changes" => effect.structure_changes,
         "created_objects" => effect.created_objects,
         "updated_objects" => effect.updated_objects
       })}
    end
  end

  defp compute(state, ops), do: WorkStructure.apply_slots(state, ops, bindings(state, ops))

  defp normalize(list, allocator, work_id) when is_list(list) and list != [] do
    try do
      {ops, wire, locals} =
        Enum.reduce(list, {[], [], %{}}, fn raw, {ops, wire, locals} ->
          {op, normalized, next_locals} = operation!(raw, locals, allocator, work_id)
          {[op | ops], [normalized | wire], next_locals}
        end)

      {:ok, Enum.reverse(ops), Enum.reverse(wire), locals}
    catch
      {:structure_input, reason} -> {:error, reason}
    end
  end

  defp normalize(_, _, _), do: {:error, :invalid_structure_operations}

  defp operation!(%{"op" => name} = raw, locals, allocator, work_id) when name in @operations do
    {required, optional} = operation_fields()[name]

    {required, optional} =
      case {allocator, name} do
        {:stored, "reserve"} -> {List.delete(required, "kind") ++ ["slot_ref"], []}
        {:stored, "create_attach"} -> {List.delete(required, "kind") ++ ["object_ref"], []}
        {:stored, _} -> {required, []}
        _ -> {required, optional}
      end

    require!(keys(raw, ["op" | required], optional))

    case name do
      "reserve" ->
        owner = resolve!(raw["owner_ref"], locals, :object)
        kind = child_kind!(owner)
        require_intended_kind!(allocator, raw["kind"], kind, name, owner)
        slot = new_ref!(allocator, raw["slot_ref"], :slot, kind)
        pos = position!(raw["position"], locals)
        locals = bind_local!(locals, raw["as"], slot)

        {{:reserve, slot, owner, pos},
         %{
           "op" => name,
           "slot_ref" => wire(slot),
           "owner_ref" => wire(owner),
           "position" => position_wire(pos)
         }, locals}

      "create_attach" ->
        slot = resolve!(raw["slot_ref"], locals, :slot)
        {:slot, kind, _} = slot
        require_intended_kind!(allocator, raw["kind"], kind, name, slot)
        require!(keys(raw["object"], ["title"], []))
        ensure!(text?(raw["object"]["title"]), :invalid_structure_title)
        object_ref = new_ref!(allocator, raw["object_ref"], :object, kind)

        object = %{
          id: elem(object_ref, 1),
          work_id: work_id,
          title: raw["object"]["title"],
          status: "PLANNED"
        }

        locals = bind_local!(locals, raw["as"], object_ref)

        {{:create_attach, slot, object},
         %{
           "op" => name,
           "slot_ref" => wire(slot),
           "object_ref" => wire(object_ref),
           "object" => raw["object"]
         }, locals}

      "attach" ->
        slot = resolve!(raw["slot_ref"], locals, :slot)
        object = resolve!(raw["object_ref"], locals, :object)

        {{:attach, slot, object},
         %{"op" => name, "slot_ref" => wire(slot), "object_ref" => wire(object)}, locals}

      "rename_object" ->
        object = resolve!(raw["object_ref"], locals, :object)
        ensure!(ref_kind(object) in @kinds and text?(raw["title"]), :invalid_structure_title)

        {{:rename_object, object, raw["title"]},
         %{"op" => name, "object_ref" => wire(object), "title" => raw["title"]}, locals}

      "move_slot" ->
        slot = resolve!(raw["slot_ref"], locals, :slot)
        owner = resolve!(raw["owner_ref"], locals, :object)
        pos = position!(raw["position"], locals)

        {{:move_slot, slot, owner, pos},
         %{
           "op" => name,
           "slot_ref" => wire(slot),
           "owner_ref" => wire(owner),
           "position" => position_wire(pos)
         }, locals}

      name when name in ["detach", "remove_slot"] ->
        slot = resolve!(raw["slot_ref"], locals, :slot)
        op = if name == "detach", do: :detach, else: :remove_slot
        {{op, slot}, %{"op" => name, "slot_ref" => wire(slot)}, locals}

      name when name in ["move_attachment", "swap_attachments"] ->
        {first_key, second_key, op} =
          if name == "move_attachment",
            do: {"source_slot_ref", "target_slot_ref", :move_attachment},
            else: {"first_slot_ref", "second_slot_ref", :swap_attachments}

        first = resolve!(raw[first_key], locals, :slot)
        second = resolve!(raw[second_key], locals, :slot)

        {{op, first, second},
         %{"op" => name, first_key => wire(first), second_key => wire(second)}, locals}
    end
  end

  defp operation!(_, _, _, _), do: fail!(:invalid_structure_operation)

  defp new_ref!({:new, allocate}, _, namespace, kind) do
    id = allocate.()
    ensure!(uuid?(id), :invalid_structure_identity)
    if namespace == :slot, do: {:slot, kind, id}, else: {kind, id}
  end

  defp new_ref!(:stored, value, namespace, kind) do
    ref = resolve!(value, %{}, namespace)
    ensure!(ref_kind(ref) == kind, :structure_ref_kind_mismatch)
    ref
  end

  defp bind_local!(locals, nil, _), do: locals

  defp bind_local!(locals, key, ref) do
    ensure!(
      text?(key) and not String.contains?(key, ":") and not Map.has_key?(locals, key),
      :invalid_local_structure_ref
    )

    Map.put(locals, key, ref)
  end

  defp resolve!("local:" <> key, locals, namespace) do
    ref = locals[key]
    ensure!(namespace?(ref, namespace), :invalid_local_structure_ref)
    ref
  end

  defp resolve!(value, _, namespace) do
    case parse_ref(value) do
      {:ok, ref} ->
        ensure!(namespace?(ref, namespace), :structure_ref_kind_mismatch)
        ref

      _ ->
        fail!(:invalid_structure_ref)
    end
  end

  def parse_ref(value) when is_binary(value) do
    case String.split(value, ":") do
      ["slot", kind, id] ->
        with {:ok, type} <- kind_atom(kind, @kinds),
             true <- uuid?(id),
             do: {:ok, {:slot, type, id}}

      [kind, id] ->
        with {:ok, type} <- kind_atom(kind, [:work | @kinds]),
             true <- uuid?(id),
             do: {:ok, {type, id}}

      _ ->
        {:error, :invalid_structure_ref}
    end
    |> case do
      {:ok, _} = ok -> ok
      _ -> {:error, :invalid_structure_ref}
    end
  end

  def parse_ref(_), do: {:error, :invalid_structure_ref}

  defp kind_atom(value, kinds) do
    case Enum.find(kinds, &(Atom.to_string(&1) == value)) do
      nil -> {:error, :invalid_structure_kind}
      kind -> {:ok, kind}
    end
  end

  def wire({:slot, kind, id}), do: "slot:#{kind}:#{id}"
  def wire({kind, id}), do: "#{kind}:#{id}"
  def wire(nil), do: nil

  defp namespace?({:slot, _, _}, :slot), do: true
  defp namespace?({_, _}, :object), do: true
  defp namespace?(_, _), do: false
  defp ref_kind({:slot, kind, _}), do: kind
  defp ref_kind({kind, _}), do: kind

  # Model input states intended type; persisted typed refs already carry it.
  defp require_intended_kind!(:stored, _requested, _actual, _operation, _ref), do: :ok

  defp require_intended_kind!({:new, _}, requested, actual, operation, ref) do
    ensure!(requested in Enum.map(@kinds, &Atom.to_string/1), :invalid_structure_kind)

    ensure!(
      requested == Atom.to_string(actual),
      {:structure_kind_mismatch,
       %{
         operation: operation,
         requested: requested,
         actual: Atom.to_string(actual),
         ref: wire(ref)
       }}
    )
  end

  defp child_kind!({:work, _}), do: :volume
  defp child_kind!({:volume, _}), do: :chapter
  defp child_kind!({:chapter, _}), do: :scene
  defp child_kind!(_), do: fail!(:invalid_structure_owner)

  defp position!(%{"kind" => kind} = value, _locals) when kind in ["first", "last"] do
    require!(keys(value, ["kind"], []))
    if kind == "first", do: :first, else: :last
  end

  defp position!(%{"kind" => kind} = value, locals) when kind in ["before", "after"] do
    require!(keys(value, ["kind", "anchor_slot_ref"], []))

    {if(kind == "before", do: :before, else: :after),
     resolve!(value["anchor_slot_ref"], locals, :slot)}
  end

  defp position!(_, _), do: fail!(:invalid_structure_position)

  defp position_wire(kind) when kind in [:first, :last], do: %{"kind" => Atom.to_string(kind)}

  defp position_wire({kind, anchor}),
    do: %{"kind" => Atom.to_string(kind), "anchor_slot_ref" => wire(anchor)}

  defp keys(map, required, optional) when is_map(map) do
    if Enum.all?(required, &Map.has_key?(map, &1)) and
         Map.keys(map) -- (required ++ optional) == [],
       do: :ok,
       else: {:error, :invalid_structure_input}
  end

  defp keys(_, _, _), do: {:error, :invalid_structure_input}
  defp require!(:ok), do: :ok
  defp require!({:error, reason}), do: fail!(reason)
  defp ensure!(true, _), do: :ok
  defp ensure!(_, reason), do: fail!(reason)
  defp fail!(reason), do: throw({:structure_input, reason})
  defp text?(value), do: is_binary(value) and String.trim(value) != ""

  defp uuid?(value),
    do:
      is_binary(value) and
        Regex.match?(~r/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/, value)

  # Local bindings and actual owner path are independent of derived numbering.
  # Order-changing operations additionally bind only the affected owner lists.
  @doc "The same dependency basis used by a real reserve, without allocating an object."
  def position_basis(state, owner, position) do
    {:ok, basis(state, [{:reserve, nil, owner, position!(position, %{})}])}
  end

  defp basis(state, ops) do
    ops
    |> Enum.flat_map(&dependencies(state, &1))
    |> Enum.uniq()
    |> Enum.sort()
    |> Enum.flat_map(fn
      {:binding, ref} ->
        case WorkStructure.slot_binding(state, ref) do
          {:ok, binding} ->
            [
              %{
                "kind" => "binding",
                "target_ref" => wire(ref),
                "value" => binding_wire(binding),
                "owner_path" => owner_path(state, binding.owner_ref)
              }
            ]

          _ ->
            []
        end

      {:owner, ref} ->
        if object_exists?(state, ref),
          do: [%{"kind" => "owner", "target_ref" => wire(ref), "value" => owner_path(state, ref)}],
          else: []

      {:order, ref} ->
        if object_exists?(state, ref),
          do: [%{"kind" => "order", "target_ref" => wire(ref), "value" => order(state, ref)}],
          else: []

      {:title, {kind, id} = ref} ->
        case Enum.find(Map.fetch!(state, @objects[kind]), &(&1.id == id)) do
          nil -> []
          object -> [%{"kind" => "title", "target_ref" => wire(ref), "value" => object.title}]
        end

      {:object, ref} ->
        if object_exists?(state, ref),
          do: [
            %{"kind" => "object", "target_ref" => wire(ref), "value" => owner_path(state, ref)}
          ],
          else: []
    end)
  end

  defp dependencies(state, {:reserve, _, owner, position}),
    do: [{:owner, owner}, {:order, owner}] ++ anchor_dependency(state, position)

  defp dependencies(state, {:move_slot, slot, owner, position}),
    do:
      slot_dependencies(state, slot, true) ++
        [{:owner, owner}, {:order, owner}] ++ anchor_dependency(state, position)

  defp dependencies(state, {:remove_slot, slot}), do: slot_dependencies(state, slot, true)
  defp dependencies(state, {:detach, slot}), do: slot_dependencies(state, slot, false)
  defp dependencies(state, {:create_attach, slot, _}), do: slot_dependencies(state, slot, false)

  defp dependencies(_state, {:rename_object, ref, _}), do: [{:title, ref}]

  defp dependencies(state, {:attach, slot, object}),
    do: slot_dependencies(state, slot, false) ++ [{:object, object}]

  defp dependencies(state, {op, first, second}) when op in [:move_attachment, :swap_attachments],
    do: slot_dependencies(state, first, false) ++ slot_dependencies(state, second, false)

  defp anchor_dependency(state, {_, ref}), do: slot_dependencies(state, ref, false)
  defp anchor_dependency(_, _), do: []

  defp slot_dependencies(state, slot, order?) do
    case WorkStructure.slot_binding(state, slot) do
      {:ok, binding} ->
        [{:binding, slot}] ++ if(order?, do: [{:order, binding.owner_ref}], else: [])

      _ ->
        []
    end
  end

  defp bindings(state, ops) do
    ops
    |> Enum.flat_map(&dependencies(state, &1))
    |> Enum.uniq()
    |> Enum.flat_map(fn
      {:binding, ref} ->
        case WorkStructure.slot_binding(state, ref) do
          {:ok, b} -> [b]
          _ -> []
        end

      _ ->
        []
    end)
  end

  defp binding_wire(binding),
    do: %{
      "slot_ref" => wire(binding.slot_ref),
      "work_id" => binding.work_id,
      "owner_ref" => wire(binding.owner_ref),
      "object_ref" => wire(binding.object_ref),
      "binding_revision" => binding.binding_revision
    }

  defp object_exists?(state, {:work, id}), do: id == state.work_id

  defp object_exists?(state, {kind, id}) when kind in @kinds,
    do: Enum.any?(Map.fetch!(state, @objects[kind]), &(&1.id == id))

  defp object_exists?(_, _), do: false

  # A fill remains independent from unrelated renumbering, but must not
  # silently target a now detached or differently attached ancestor.
  def owner_path(_state, {:work, id}), do: [%{"object_ref" => wire({:work, id})}]

  def owner_path(state, {kind, id} = object) when kind in @kinds do
    case Enum.find(state.slots, &(&1.kind == kind and &1.object_id == id)) do
      nil ->
        [%{"object_ref" => wire(object), "binding" => nil}]

      slot ->
        {:ok, binding} = WorkStructure.slot_binding(state, {:slot, kind, slot.id})

        [
          %{"object_ref" => wire(object), "binding" => binding_wire(binding)}
          | owner_path(state, binding.owner_ref)
        ]
    end
  end

  defp order(state, {kind, id}) do
    child = Enum.find(@owners, fn {_, parent} -> parent == kind end)

    case child do
      {child_kind, _} ->
        state.slots
        |> Enum.filter(&(&1.kind == child_kind and &1.owner_id == id))
        |> Enum.sort_by(& &1.seq)
        |> Enum.map(&wire({:slot, &1.kind, &1.id}))

      nil ->
        []
    end
  end

  @doc "Actual effect of the committed structure operation; wire refs never expose typed tuples."
  def effect(before, %{next: next, slot_changes: changes, created_objects: objects} = plan) do
    updates = Map.get(plan, :updated_objects, [])

    %{
      kind: :structure,
      structure_changes:
        Enum.map(changes, fn c ->
          %{
            "slot_ref" => wire(c.slot_ref),
            "before" => slot_fact(c.before),
            "after" => slot_fact(c.after)
          }
        end),
      created_objects: Enum.map(objects, &wire(&1.object_ref)),
      updated_objects:
        Enum.map(updates, fn u ->
          %{"object_ref" => wire(u.object_ref), "before" => u.before, "after" => u.after}
        end),
      preview:
        ([preview(before, next, changes)] ++
           Enum.map(objects, fn %{object: object} -> "新增创作对象：#{object.title}" end) ++
           Enum.map(updates, fn u -> "名称：#{u.before} → #{u.after}" end))
        |> Enum.reject(&(&1 == ""))
        |> Enum.join("\n"),
      before_version: WorkStructure.version(before),
      after_version: WorkStructure.version(next)
    }
  end

  defp slot_fact(nil), do: nil

  defp slot_fact(slot) do
    %{
      "owner_ref" => wire({@owners[slot.kind], slot.owner_id}),
      "object_ref" => if(slot.object_id, do: wire({slot.kind, slot.object_id})),
      "seq" => slot.seq,
      "binding_revision" => slot.binding_revision
    }
  end

  @doc "Human-facing actual local positions and occupancy, without exposing machine identities."
  def preview(before, after_state, changes) do
    Enum.map_join(changes, "\n", fn change ->
      old = describe(before, change.before)
      new = describe(after_state, change.after)
      "#{old} → #{new}"
    end)
  end

  defp describe(_, nil), do: "无位置"

  defp describe(state, slot) do
    unit = %{volume: "卷", chapter: "章", scene: "场"}[slot.kind]

    owner =
      case @owners[slot.kind] do
        :work -> "全书"
        kind -> object_title(state, kind, slot.owner_id)
      end

    title = if slot.object_id, do: object_title(state, slot.kind, slot.object_id), else: "空位置"
    "#{owner} · 第#{slot.seq}#{unit}（#{title}）"
  end

  defp object_title(state, kind, id) do
    row = Enum.find(Map.fetch!(state, @objects[kind]), &(&1.id == id))
    if row, do: row.title, else: "对象不可用"
  end
end
