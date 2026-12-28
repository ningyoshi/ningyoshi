defmodule Ningyoshi.Run do
  @moduledoc """
  A workflow run and its recorded domain state.

  Identity is the `{installation_id, id}` pair. A run is bound to its resolved
  plan and records the initiating principal, a frozen task snapshot, the
  resolved workflow revision and inputs, zero or more resource bindings,
  ordered decisions and attempts, and its current
  `{:active, step} | {:stopped, stop_state}` state. No project or repository
  is mandatory.
  """

  alias Ningyoshi.Plan
  alias Ningyoshi.ResourceBinding
  alias Ningyoshi.Run.Attempt
  alias Ningyoshi.Run.Decision

  @enforce_keys [
    :plan,
    :installation_id,
    :id,
    :principal,
    :task,
    :workflow_revision,
    :inputs,
    :bindings,
    :decisions,
    :attempts,
    :state
  ]
  defstruct [
    :plan,
    :installation_id,
    :id,
    :principal,
    :task,
    :workflow_revision,
    :inputs,
    :bindings,
    :decisions,
    :attempts,
    :state
  ]

  @type state :: {:active, atom()} | {:stopped, atom()}
  @type t :: %__MODULE__{
          plan: Plan.t(),
          installation_id: String.t(),
          id: String.t(),
          principal: map(),
          task: map(),
          workflow_revision: String.t(),
          inputs: map(),
          bindings: [ResourceBinding.t()],
          decisions: [Decision.t()],
          attempts: [Attempt.t()],
          state: state()
        }

  @spec new(Plan.t(), map()) :: {:ok, t()} | {:error, [term()]}
  def new(%Plan{} = plan, attrs) when is_map(attrs) do
    case Plan.validate(plan) do
      {:ok, plan} ->
        {installation_id, errors} = validate_string_attr(attrs, :installation_id, [])
        {id, errors} = validate_string_attr(attrs, :id, errors)
        {principal, errors} = validate_principal(Map.get(attrs, :principal), errors)
        {task, errors} = validate_task(Map.get(attrs, :task), errors)
        {bindings, errors} = validate_bindings(attrs, errors)

        if errors == [] do
          {:ok,
           %__MODULE__{
             plan: plan,
             installation_id: installation_id,
             id: id,
             principal: principal,
             task: task,
             workflow_revision: plan.revision,
             inputs: plan.inputs,
             bindings: bindings,
             decisions: [],
             attempts: [],
             state: {:active, plan.workflow.start_step}
           }}
        else
          {:error, Enum.reverse(errors)}
        end

      {:error, errors} ->
        {:error, errors}
    end
  end

  defp validate_string_attr(attrs, field, errors) do
    case Map.get(attrs, field) do
      nil ->
        {nil, [{:missing_field, field} | errors]}

      value when is_binary(value) ->
        if String.trim(value) == "" do
          {nil, [{:invalid_field, field} | errors]}
        else
          {value, errors}
        end

      _other ->
        {nil, [{:invalid_field, field} | errors]}
    end
  end

  defp validate_principal(nil, errors), do: {nil, [{:missing_field, :principal} | errors]}

  defp validate_principal(principal, errors) when is_map(principal) do
    id = Map.get(principal, :id)
    kind = Map.get(principal, :kind)

    valid? =
      is_binary(id) and String.trim(id) != "" and
        (not Map.has_key?(principal, :kind) or (is_atom(kind) and not is_nil(kind)))

    if valid? do
      {principal, errors}
    else
      {nil, [{:invalid_field, :principal} | errors]}
    end
  end

  defp validate_principal(_other, errors) do
    {nil, [{:invalid_field, :principal} | errors]}
  end

  defp validate_task(nil, errors), do: {nil, [{:missing_field, :task} | errors]}

  defp validate_task(task, errors) when is_map(task) do
    if map_size(task) > 0 do
      {task, errors}
    else
      {nil, [{:invalid_field, :task} | errors]}
    end
  end

  defp validate_task(_other, errors), do: {nil, [{:invalid_field, :task} | errors]}

  defp validate_bindings(attrs, errors) do
    case Map.get(attrs, :bindings, []) do
      bindings when is_list(bindings) ->
        {valid, _seen, errors} =
          Enum.reduce(bindings, {[], MapSet.new(), errors}, fn raw, {acc, seen, errs} ->
            case ResourceBinding.new(raw) do
              {:ok, binding} ->
                if MapSet.member?(seen, binding.alias) do
                  {acc, seen, [{:duplicate_binding_alias, binding.alias} | errs]}
                else
                  {acc ++ [binding], MapSet.put(seen, binding.alias), errs}
                end

              {:error, reasons} ->
                errs =
                  Enum.reduce(reasons, errs, fn reason, acc_errs ->
                    [{:invalid_binding, reason} | acc_errs]
                  end)

                {acc, seen, errs}
            end
          end)

        {valid, errors}

      _other ->
        {[], [{:invalid_field, :bindings} | errors]}
    end
  end
end
