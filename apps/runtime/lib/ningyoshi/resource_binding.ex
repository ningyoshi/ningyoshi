defmodule Ningyoshi.ResourceBinding do
  @moduledoc """
  Binds a stable run-local alias to an installation resource identity.

  A resource identity includes its namespace or authority so equal names on
  different hosts stay distinct. `pinned_input` optionally records a pinned
  revision or other input for the resource, and `operations` lists the
  requested operations.
  """

  @enforce_keys [:alias, :resource, :operations]
  defstruct [:alias, :resource, :pinned_input, :operations]

  @type resource_identity :: %{
          namespace: String.t(),
          kind: atom(),
          id: String.t()
        }
  @type t :: %__MODULE__{
          alias: atom(),
          resource: resource_identity(),
          pinned_input: term(),
          operations: [atom()]
        }

  @spec new(map() | t()) :: {:ok, t()} | {:error, [term()]}
  def new(%__MODULE__{} = binding), do: new(Map.from_struct(binding))

  def new(attrs) when is_map(attrs) do
    {alias_name, errors} = validate_alias(Map.get(attrs, :alias), [])
    {resource, errors} = validate_resource(Map.get(attrs, :resource), errors)
    {operations, errors} = validate_operations(Map.get(attrs, :operations), errors)

    if errors == [] do
      {:ok,
       %__MODULE__{
         alias: alias_name,
         resource: resource,
         pinned_input: Map.get(attrs, :pinned_input),
         operations: operations
       }}
    else
      {:error, Enum.reverse(errors)}
    end
  end

  def new(_other), do: {:error, [{:invalid_field, :binding}]}

  defp validate_alias(nil, errors), do: {nil, [{:missing_field, :alias} | errors]}

  defp validate_alias(alias_name, errors) when is_atom(alias_name) do
    {alias_name, errors}
  end

  defp validate_alias(_other, errors), do: {nil, [{:invalid_field, :alias} | errors]}

  defp validate_resource(resource, errors) when is_map(resource) do
    namespace = Map.get(resource, :namespace)
    kind = Map.get(resource, :kind)
    id = Map.get(resource, :id)

    errors =
      add_unless(errors, valid_string?(namespace), {:invalid_field, {:resource, :namespace}})

    errors =
      add_unless(errors, is_atom(kind) and not is_nil(kind), {:invalid_field, {:resource, :kind}})

    errors = add_unless(errors, valid_string?(id), {:invalid_field, {:resource, :id}})

    if valid_string?(namespace) and is_atom(kind) and not is_nil(kind) and valid_string?(id) do
      {%{namespace: namespace, kind: kind, id: id}, errors}
    else
      {nil, errors}
    end
  end

  defp validate_resource(_other, errors) do
    {nil, [{:invalid_field, :resource} | errors]}
  end

  defp validate_operations(operations, errors) when is_list(operations) and operations != [] do
    {valid, _seen, errors} =
      Enum.reduce(operations, {[], MapSet.new(), errors}, fn operation, {acc, seen, errs} ->
        cond do
          not is_atom(operation) or is_nil(operation) ->
            {acc, seen, [{:invalid_field, :operations} | errs]}

          MapSet.member?(seen, operation) ->
            {acc, seen, [{:duplicate_operation, operation} | errs]}

          true ->
            {acc ++ [operation], MapSet.put(seen, operation), errs}
        end
      end)

    {valid, errors}
  end

  defp validate_operations(_other, errors) do
    {[], [{:invalid_field, :operations} | errors]}
  end

  defp valid_string?(value), do: is_binary(value) and String.trim(value) != ""

  defp add_unless(errors, true, _error), do: errors
  defp add_unless(errors, false, error), do: [error | errors]
end
