defmodule Ningyoshi.Workflow do
  @moduledoc """
  Validated workflow definition.

  A definition contains named steps, their capability requirements and declared
  outcomes with transition targets, stop states (`:terminal` or `:paused`),
  base inputs, resource aliases and executor preferences, and the fields that
  profiles and run overrides may override.

  `validate/1` collects all definition errors and returns `{:ok, workflow}` or
  `{:error, reasons}`. It accepts a definition map or a workflow struct; a
  struct is revalidated so callers cannot bypass validation by mutating it.
  It does not perform I/O and has no dependency on plugins, storage or
  transport.
  """

  alias Ningyoshi.Workflow.Step

  @override_categories [:inputs, :resource_aliases, :executor_preferences]
  @stop_state_kinds [:terminal, :paused]

  @enforce_keys [
    :name,
    :revision,
    :start_step,
    :steps,
    :inputs,
    :resource_aliases,
    :executor_preferences,
    :stop_states,
    :overridable
  ]
  defstruct [
    :name,
    :revision,
    :start_step,
    :steps,
    :inputs,
    :resource_aliases,
    :executor_preferences,
    :stop_states,
    :overridable
  ]

  @type capability :: %{name: String.t(), version: pos_integer()}
  @type stop_state_kind :: :terminal | :paused

  @type t :: %__MODULE__{
          name: String.t(),
          revision: String.t(),
          start_step: atom(),
          steps: %{optional(atom()) => Step.t()},
          inputs: map(),
          resource_aliases: map(),
          executor_preferences: map(),
          stop_states: %{optional(atom()) => stop_state_kind()},
          overridable: %{
            inputs: [term()],
            resource_aliases: [term()],
            executor_preferences: [term()]
          }
        }

  @spec validate(term()) :: {:ok, t()} | {:error, [term()]}
  def validate(%__MODULE__{} = workflow) do
    case validate(workflow_to_definition(workflow)) do
      {:ok, validated} ->
        if validated === workflow do
          {:ok, validated}
        else
          {:error, [{:invalid_field, :workflow}]}
        end

      {:error, errors} ->
        {:error, errors}
    end
  end

  def validate(definition) when is_map(definition) do
    {name, errors} = validate_string_field(definition, :name, [])
    {revision, errors} = validate_string_field(definition, :revision, errors)
    {stop_states, errors} = validate_stop_states(definition, errors)
    {steps, step_names, errors} = validate_steps(definition, stop_states, errors)
    {start_step, errors} = validate_start_step(definition, steps, errors)
    {inputs, errors} = validate_map_field(definition, :inputs, errors)
    {resource_aliases, errors} = validate_map_field(definition, :resource_aliases, errors)
    {executor_preferences, errors} = validate_map_field(definition, :executor_preferences, errors)
    {overridable, errors} = validate_overridable(definition, errors)

    errors =
      Enum.reduce(step_names, errors, fn name, errs ->
        if Map.has_key?(stop_states, name) do
          [{:ambiguous_target, name} | errs]
        else
          errs
        end
      end)

    if errors == [] do
      {:ok,
       %__MODULE__{
         name: name,
         revision: revision,
         start_step: start_step,
         steps: steps,
         inputs: inputs,
         resource_aliases: resource_aliases,
         executor_preferences: executor_preferences,
         stop_states: stop_states,
         overridable: overridable
       }}
    else
      {:error, Enum.reverse(errors)}
    end
  end

  def validate(_definition), do: {:error, [{:invalid_field, :definition}]}

  defp workflow_to_definition(%__MODULE__{} = workflow) do
    %{
      name: workflow.name,
      revision: workflow.revision,
      start_step: workflow.start_step,
      steps: steps_to_definition(workflow.steps),
      inputs: workflow.inputs,
      resource_aliases: workflow.resource_aliases,
      executor_preferences: workflow.executor_preferences,
      stop_states: workflow.stop_states,
      overridable: workflow.overridable
    }
  end

  defp steps_to_definition(steps) when is_map(steps) and not is_struct(steps) do
    Enum.map(steps, fn
      {_name, %Step{} = step} ->
        %{name: step.name, capabilities: step.capabilities, outcomes: step.outcomes}

      {name, other} ->
        %{name: name, capabilities: other}
    end)
  end

  defp steps_to_definition(other), do: other

  defp validate_string_field(definition, field, errors) do
    case Map.get(definition, field) do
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

  defp validate_map_field(definition, field, errors) do
    case Map.fetch(definition, field) do
      :error ->
        {%{}, errors}

      {:ok, value} when is_map(value) ->
        {value, errors}

      {:ok, _other} ->
        {%{}, [{:invalid_field, field} | errors]}
    end
  end

  defp validate_stop_states(definition, errors) do
    case Map.get(definition, :stop_states) do
      nil ->
        {%{}, [{:missing_field, :stop_states} | errors]}

      states when is_map(states) and map_size(states) > 0 ->
        Enum.reduce(states, {%{}, errors}, fn {name, kind}, {acc, errs} ->
          cond do
            not is_atom(name) or is_nil(name) ->
              {acc, [{:invalid_stop_state, name} | errs]}

            kind not in @stop_state_kinds ->
              {Map.put(acc, name, kind), [{:invalid_stop_state, name} | errs]}

            true ->
              {Map.put(acc, name, kind), errs}
          end
        end)

      _other ->
        {%{}, [{:invalid_field, :stop_states} | errors]}
    end
  end

  defp validate_steps(definition, stop_states, errors) do
    case Map.get(definition, :steps) do
      steps when is_list(steps) and steps != [] ->
        {named, errors} = collect_steps(steps, errors)
        step_names = MapSet.new(named, fn {name, _step} -> name end)

        {step_map, errors} =
          Enum.reduce(named, {%{}, errors}, fn {name, step}, {acc, errs} ->
            {struct, errs} = build_step(name, step, step_names, stop_states, errs)
            {Map.put(acc, name, struct), errs}
          end)

        {step_map, step_names, errors}

      _other ->
        {%{}, MapSet.new(), [{:invalid_field, :steps} | errors]}
    end
  end

  defp collect_steps(steps, errors) do
    {named, _seen, errors} =
      steps
      |> Enum.with_index()
      |> Enum.reduce({[], MapSet.new(), errors}, fn {step, index}, {named, seen, errs} ->
        cond do
          not is_map(step) ->
            {named, seen, [{:invalid_field, {:step, index}} | errs]}

          true ->
            name = Map.get(step, :name)

            cond do
              not is_atom(name) or is_nil(name) ->
                {named, seen, [{:invalid_field, {:step, index, :name}} | errs]}

              MapSet.member?(seen, name) ->
                {named, seen, [{:duplicate_step, name} | errs]}

              true ->
                {[{name, step} | named], MapSet.put(seen, name), errs}
            end
        end
      end)

    {Enum.reverse(named), errors}
  end

  defp build_step(name, step, step_names, stop_states, errors) do
    {capabilities, errors} = validate_capabilities(name, Map.get(step, :capabilities), errors)

    {outcomes, errors} =
      validate_outcomes(name, Map.get(step, :outcomes), step_names, stop_states, errors)

    {%Step{name: name, capabilities: capabilities, outcomes: outcomes}, errors}
  end

  defp validate_capabilities(step_name, capabilities, errors) when is_list(capabilities) do
    Enum.reduce(capabilities, {[], MapSet.new(), errors}, fn
      capability, {acc, seen, errs} when is_map(capability) ->
        cap_name = Map.get(capability, :name)
        version = Map.get(capability, :version)

        cond do
          not is_binary(cap_name) or String.trim(cap_name) == "" ->
            {acc, seen, [{:invalid_capability, step_name, {:invalid_field, :name}} | errs]}

          not is_integer(version) or version <= 0 ->
            {acc, seen, [{:invalid_capability, step_name, {:invalid_field, :version}} | errs]}

          MapSet.member?(seen, cap_name) ->
            {acc, seen, [{:duplicate_capability, step_name, cap_name} | errs]}

          true ->
            {acc ++ [%{name: cap_name, version: version}], MapSet.put(seen, cap_name), errs}
        end

      _other, {acc, seen, errs} ->
        {acc, seen, [{:invalid_capability, step_name, {:invalid_field, :capability}} | errs]}
    end)
    |> then(fn {acc, _seen, errs} -> {acc, errs} end)
  end

  defp validate_capabilities(step_name, _capabilities, errors) do
    {[], [{:invalid_field, {:step, step_name, :capabilities}} | errors]}
  end

  defp validate_outcomes(step_name, outcomes, step_names, stop_states, errors)
       when is_map(outcomes) and map_size(outcomes) > 0 do
    {valid, errors} =
      Enum.reduce(outcomes, {%{}, errors}, fn {outcome, target}, {acc, errs} ->
        cond do
          not is_atom(outcome) or is_nil(outcome) ->
            {acc, [{:invalid_outcome, step_name, outcome} | errs]}

          not is_atom(target) or is_nil(target) ->
            {acc, [{:unknown_transition_target, step_name, outcome, target} | errs]}

          MapSet.member?(step_names, target) or Map.has_key?(stop_states, target) ->
            {Map.put(acc, outcome, target), errs}

          true ->
            {acc, [{:unknown_transition_target, step_name, outcome, target} | errs]}
        end
      end)

    {valid, errors}
  end

  defp validate_outcomes(step_name, _outcomes, _step_names, _stop_states, errors) do
    {%{}, [{:invalid_field, {:step, step_name, :outcomes}} | errors]}
  end

  defp validate_start_step(definition, steps, errors) do
    case Map.get(definition, :start_step) do
      nil ->
        {nil, [{:missing_field, :start_step} | errors]}

      step when is_atom(step) ->
        if Map.has_key?(steps, step) do
          {step, errors}
        else
          {step, [{:unknown_start_step, step} | errors]}
        end

      _other ->
        {nil, [{:invalid_field, :start_step} | errors]}
    end
  end

  defp validate_overridable(definition, errors) do
    default = %{inputs: [], resource_aliases: [], executor_preferences: []}

    case Map.get(definition, :overridable, default) do
      value when is_map(value) ->
        Enum.reduce(value, {default, errors}, fn {category, keys}, {acc, errs} ->
          cond do
            category not in @override_categories ->
              {acc, [{:unknown_override_category, category} | errs]}

            not is_list(keys) ->
              {acc, [{:invalid_field, {:overridable, category}} | errs]}

            true ->
              {keys, errs} = validate_override_keys(category, keys, errs)
              {Map.put(acc, category, keys), errs}
          end
        end)

      _other ->
        {default, [{:invalid_field, :overridable} | errors]}
    end
  end

  defp validate_override_keys(category, keys, errors) do
    {unique, _seen, errors} =
      Enum.reduce(keys, {[], MapSet.new(), errors}, fn key, {acc, seen, errs} ->
        if MapSet.member?(seen, key) do
          {acc, seen, [{:duplicate_override_key, category, key} | errs]}
        else
          {acc ++ [key], MapSet.put(seen, key), errs}
        end
      end)

    {unique, errors}
  end
end
