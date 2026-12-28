defmodule Ningyoshi.Plan do
  @moduledoc """
  Resolved, immutable execution plan pinned to a workflow revision.

  `resolve/2` validates the workflow definition, applies base values, an
  explicitly selected profile, and explicit run overrides in that order, and
  records the provenance of each resolved value. Only fields declared
  overridable by the workflow may be overridden. The resolved plan contains
  all data needed to evaluate transitions without plugins, storage or
  transport.
  """

  alias Ningyoshi.Workflow

  @categories [:inputs, :resource_aliases, :executor_preferences]

  @enforce_keys [
    :revision,
    :workflow,
    :inputs,
    :resource_aliases,
    :executor_preferences,
    :provenance
  ]
  defstruct [
    :revision,
    :workflow,
    :inputs,
    :resource_aliases,
    :executor_preferences,
    :provenance
  ]

  @type provenance_source :: :base | :run | {:profile, String.t()}
  @type t :: %__MODULE__{
          revision: String.t(),
          workflow: Workflow.t(),
          inputs: map(),
          resource_aliases: map(),
          executor_preferences: map(),
          provenance: %{
            inputs: %{optional(term()) => provenance_source()},
            resource_aliases: %{optional(term()) => provenance_source()},
            executor_preferences: %{optional(term()) => provenance_source()}
          }
        }

  @spec resolve(map() | Workflow.t(), keyword()) :: {:ok, t()} | {:error, [term()]}
  def resolve(definition, opts \\ [])

  def resolve(definition, opts) when is_list(opts) do
    if Keyword.keyword?(opts) do
      case Workflow.validate(definition) do
        {:ok, workflow} -> resolve_workflow(workflow, opts)
        {:error, errors} -> {:error, errors}
      end
    else
      {:error, [{:invalid_field, :options}]}
    end
  end

  def resolve(_definition, _opts), do: {:error, [{:invalid_field, :options}]}

  @doc """
  Validates a resolved plan, including its workflow struct, revision pinning,
  resolved values, and provenance against base values and allowed overrides.
  """
  @spec validate(term()) :: {:ok, t()} | {:error, [term()]}
  def validate(%__MODULE__{} = plan) do
    case Workflow.validate(plan.workflow) do
      {:error, errors} ->
        {:error, errors}

      {:ok, workflow} ->
        errors =
          []
          |> add_error(workflow !== plan.workflow, {:invalid_field, :workflow})
          |> add_error(plan.revision !== workflow.revision, {:invalid_field, :revision})
          |> validate_provenance_shape(plan.provenance)

        errors =
          Enum.reduce(@categories, errors, fn category, errs ->
            validate_category(workflow, plan, category, errs)
          end)

        if errors == [] do
          {:ok, plan}
        else
          {:error, Enum.reverse(errors)}
        end
    end
  end

  def validate(_other), do: {:error, [{:invalid_field, :plan}]}

  defp add_error(errors, false, _error), do: errors
  defp add_error(errors, true, error), do: [error | errors]

  defp validate_provenance_shape(errors, provenance)
       when is_map(provenance) and not is_struct(provenance) do
    errors =
      Enum.reduce(Map.keys(provenance), errors, fn category, errs ->
        if category in @categories do
          errs
        else
          [{:invalid_field, {:provenance, category}} | errs]
        end
      end)

    Enum.reduce(@categories, errors, fn category, errs ->
      case Map.fetch(provenance, category) do
        {:ok, value} when is_map(value) and not is_struct(value) -> errs
        _other -> [{:invalid_field, {:provenance, category}} | errs]
      end
    end)
  end

  defp validate_provenance_shape(errors, _provenance) do
    [{:invalid_field, :provenance} | errors]
  end

  defp validate_category(workflow, plan, category, errors) do
    resolved = Map.get(plan, category)
    base = Map.fetch!(workflow, category)
    allowed = Map.fetch!(workflow.overridable, category)

    if is_map(resolved) and not is_struct(resolved) do
      case provenance_map(plan.provenance, category) do
        :error ->
          errors

        {:ok, provenance} ->
          errors
          |> validate_base_keys_present(resolved, base, category)
          |> validate_resolved_entries(resolved, base, allowed, provenance, category)
          |> validate_provenance_keys(provenance, resolved, category)
      end
    else
      [{:invalid_field, category} | errors]
    end
  end

  defp provenance_map(provenance, category)
       when is_map(provenance) and not is_struct(provenance) do
    case Map.fetch(provenance, category) do
      {:ok, map} when is_map(map) and not is_struct(map) -> {:ok, map}
      _other -> :error
    end
  end

  defp provenance_map(_provenance, _category), do: :error

  defp validate_base_keys_present(errors, resolved, base, category) do
    Enum.reduce(Map.keys(base), errors, fn key, errs ->
      if Map.has_key?(resolved, key) do
        errs
      else
        [{:missing_resolved_value, category, key} | errs]
      end
    end)
  end

  defp validate_resolved_entries(errors, resolved, base, allowed, provenance, category) do
    Enum.reduce(resolved, errors, fn {key, value}, errs ->
      cond do
        not Map.has_key?(base, key) and key not in allowed ->
          [{:unsupported_override, category, key} | errs]

        true ->
          case Map.fetch(provenance, key) do
            :error ->
              [{:invalid_provenance, category, key} | errs]

            {:ok, source} ->
              validate_provenance_source(errs, category, key, value, source, base, allowed)
          end
      end
    end)
  end

  defp validate_provenance_source(errors, category, key, value, :base, base, _allowed) do
    case Map.fetch(base, key) do
      {:ok, ^value} -> errors
      _other -> [{:invalid_provenance, category, key} | errors]
    end
  end

  defp validate_provenance_source(errors, category, key, _value, :run, _base, allowed) do
    if key in allowed do
      errors
    else
      [{:invalid_provenance, category, key} | errors]
    end
  end

  defp validate_provenance_source(errors, category, key, _value, {:profile, name}, _base, allowed) do
    if key in allowed and is_binary(name) and String.trim(name) != "" do
      errors
    else
      [{:invalid_provenance, category, key} | errors]
    end
  end

  defp validate_provenance_source(errors, category, key, _value, _source, _base, _allowed) do
    [{:invalid_provenance, category, key} | errors]
  end

  defp validate_provenance_keys(errors, provenance, resolved, category) do
    Enum.reduce(provenance, errors, fn {key, _source}, errs ->
      if Map.has_key?(resolved, key) do
        errs
      else
        [{:invalid_provenance, category, key} | errs]
      end
    end)
  end

  defp resolve_workflow(workflow, opts) do
    profiles = Keyword.get(opts, :profiles, [])
    selector = Keyword.get(opts, :profile)
    overrides = Keyword.get(opts, :overrides, %{})

    {profiles_map, errors} = validate_profiles(profiles, [])

    {selected, errors} =
      case selector do
        nil ->
          {nil, errors}

        name ->
          case Map.fetch(profiles_map, name) do
            {:ok, profile} -> {profile, errors}
            :error -> {nil, [{:unknown_profile, name} | errors]}
          end
      end

    {profile_updates, errors} =
      if selected do
        collect_profile(selected, workflow, errors)
      else
        {empty_updates(), errors}
      end

    {override_updates, errors} = collect_overrides(overrides, workflow, errors)

    if errors == [] do
      base_maps = %{
        inputs: workflow.inputs,
        resource_aliases: workflow.resource_aliases,
        executor_preferences: workflow.executor_preferences
      }

      base_provenance =
        Map.new(@categories, fn category ->
          {category,
           Map.new(Map.fetch!(base_maps, category), fn {key, _value} -> {key, :base} end)}
        end)

      {maps, provenance} =
        if selected do
          apply_updates(base_maps, base_provenance, profile_updates, {:profile, selected.name})
        else
          {base_maps, base_provenance}
        end

      {maps, provenance} = apply_updates(maps, provenance, override_updates, :run)

      {:ok,
       %__MODULE__{
         revision: workflow.revision,
         workflow: workflow,
         inputs: Map.fetch!(maps, :inputs),
         resource_aliases: Map.fetch!(maps, :resource_aliases),
         executor_preferences: Map.fetch!(maps, :executor_preferences),
         provenance: provenance
       }}
    else
      {:error, Enum.reverse(errors)}
    end
  end

  defp validate_profiles(profiles, errors) when is_list(profiles) do
    Enum.reduce(profiles, {%{}, errors}, fn profile, {acc, errs} ->
      cond do
        not is_map(profile) ->
          {acc, [{:invalid_profile, :not_a_map} | errs]}

        true ->
          name = Map.get(profile, :name)

          cond do
            not is_binary(name) or String.trim(name) == "" ->
              {acc, [{:invalid_profile, {:invalid_field, :name}} | errs]}

            Map.has_key?(acc, name) ->
              {acc, [{:ambiguous_profile, name} | errs]}

            true ->
              {Map.put(acc, name, profile), errs}
          end
      end
    end)
  end

  defp validate_profiles(_profiles, errors) do
    {%{}, [{:invalid_field, :profiles} | errors]}
  end

  defp collect_profile(profile, workflow, errors) do
    Enum.reduce(profile, {empty_updates(), errors}, fn
      {:name, _name}, acc ->
        acc

      {category, values}, {acc, errs} ->
        cond do
          category not in @categories ->
            {acc, [{:unknown_override_category, category} | errs]}

          not is_map(values) ->
            {acc, [{:invalid_profile, {:invalid_field, category}} | errs]}

          true ->
            collect_category_values(acc, category, values, workflow, errs)
        end
    end)
  end

  defp collect_overrides(overrides, workflow, errors) when is_map(overrides) do
    Enum.reduce(overrides, {empty_updates(), errors}, fn {category, values}, {acc, errs} ->
      cond do
        category not in @categories ->
          {acc, [{:unknown_override_category, category} | errs]}

        not is_map(values) ->
          {acc, [{:invalid_field, {:overrides, category}} | errs]}

        true ->
          collect_category_values(acc, category, values, workflow, errs)
      end
    end)
  end

  defp collect_overrides(_overrides, _workflow, errors) do
    {empty_updates(), [{:invalid_field, :overrides} | errors]}
  end

  defp collect_category_values(acc, category, values, workflow, errors) do
    declared = Map.fetch!(workflow.overridable, category)

    Enum.reduce(values, {acc, errors}, fn {key, value}, {acc, errs} ->
      if key in declared do
        {put_in(acc, [category, key], value), errs}
      else
        {acc, [{:unsupported_override, category, key} | errs]}
      end
    end)
  end

  defp empty_updates do
    Map.new(@categories, fn category -> {category, %{}} end)
  end

  defp apply_updates(maps, provenance, updates, source) do
    Enum.reduce(@categories, {maps, provenance}, fn category, {maps_acc, prov_acc} ->
      category_updates = Map.fetch!(updates, category)

      new_maps =
        Map.put(
          maps_acc,
          category,
          Map.merge(Map.fetch!(maps_acc, category), category_updates)
        )

      new_provenance =
        Map.put(
          prov_acc,
          category,
          Map.merge(
            Map.fetch!(prov_acc, category),
            Map.new(category_updates, fn {key, _value} -> {key, source} end)
          )
        )

      {new_maps, new_provenance}
    end)
  end
end
