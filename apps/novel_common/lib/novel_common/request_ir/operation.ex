defmodule NovelCommon.RequestIR.Operation do
  @moduledoc """
  Independent application operation request. Its owner supplies actual material
  as a structured Scope; no fabricated author turn or session identity.
  """

  alias NovelCommon.RequestIR

  @doc "Construct a canonical operation from explicit source facts and source bindings."
  @spec request(map()) :: RequestIR.t()
  def request(attrs) do
    material = Map.fetch!(attrs, :material)
    profile_ref = Map.fetch!(attrs, :profile_ref)
    refs = Map.get(attrs, :source_refs, [])

    author_messages =
      case RequestIR.author_input_messages(
             Map.get(attrs, :author_text),
             Map.get(attrs, :source_input_ref)
           ) do
        {:ok, messages} -> messages
        {:error, _reason} -> raise ArgumentError, "invalid operation author input"
      end

    source =
      RequestIR.new(%{
        run: Map.get(attrs, :run) || %{profile_ref: profile_ref},
        system: RequestIR.system_envelope(Map.get(attrs, :system, [])),
        messages: [
          RequestIR.message(:scope_update, :application, [RequestIR.scope_block(material)], %{
            source_refs: refs,
            base_refs: refs
          })
          | author_messages
        ],
        tools: [],
        projection: %{},
        refs: %{base_refs: refs, observation_refs: []}
      })

    case RequestIR.validate(source) do
      :ok -> source
      {:error, reason} -> raise ArgumentError, "invalid operation request: #{inspect(reason)}"
    end
  end
end
