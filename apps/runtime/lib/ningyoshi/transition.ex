defmodule Ningyoshi.Transition do
  @moduledoc """
  Pure workflow transition rules.

  An outcome event identifies the step, declared outcome, attempt ID and actor.
  Only an outcome declared for the active step of the run's bound plan is
  accepted. On success the attempt and decision are appended and the run moves
  to its next step or stop state. Any invalid transition returns
  `{:error, reason}` and leaves the run unchanged.
  """

  alias Ningyoshi.Plan
  alias Ningyoshi.Run
  alias Ningyoshi.Run.Attempt
  alias Ningyoshi.Run.Decision

  @spec apply(Run.t(), term()) :: {:ok, Run.t()} | {:error, term()}
  def apply(%Run{} = run, event) when is_map(event) do
    with {:ok, plan} <- validate_plan(run.plan),
         {:ok, step} <- fetch_step(event),
         {:ok, outcome} <- fetch_outcome(event),
         {:ok, attempt_id} <- fetch_attempt_id(event),
         {:ok, actor} <- fetch_actor(event) do
      cond do
        match?({:stopped, _}, run.state) ->
          {:stopped, stop_state} = run.state
          {:error, {:run_stopped, stop_state}}

        true ->
          {:active, active_step} = run.state

          if step != active_step do
            {:error, {:inactive_step, active_step, step}}
          else
            apply_declared_outcome(run, plan, active_step, outcome, attempt_id, actor)
          end
      end
    end
  end

  def apply(%Run{}, _event), do: {:error, {:invalid_event, :not_a_map}}

  defp validate_plan(%Plan{} = plan) do
    case Plan.validate(plan) do
      {:ok, plan} -> {:ok, plan}
      {:error, errors} -> {:error, {:invalid_plan, errors}}
    end
  end

  defp validate_plan(_other), do: {:error, {:invalid_plan, {:invalid_field, :plan}}}

  defp apply_declared_outcome(run, plan, step_name, outcome, attempt_id, actor) do
    with {:ok, step} <- Map.fetch(plan.workflow.steps, step_name),
         outcomes when is_map(outcomes) <- Map.get(step, :outcomes) do
      case Map.fetch(outcomes, outcome) do
        :error ->
          {:error, {:undeclared_outcome, step_name, outcome}}

        {:ok, target} ->
          if Enum.any?(run.attempts, &(&1.id == attempt_id)) do
            {:error, {:duplicate_attempt, attempt_id}}
          else
            {:ok, commit(run, plan, step_name, outcome, target, attempt_id, actor)}
          end
      end
    else
      _other -> {:error, {:unknown_step, step_name}}
    end
  end

  defp commit(run, plan, step_name, outcome, target, attempt_id, actor) do
    next_state =
      if Map.has_key?(plan.workflow.steps, target) do
        {:active, target}
      else
        {:stopped, target}
      end

    attempt = %Attempt{id: attempt_id, step: step_name, outcome: outcome}

    decision = %Decision{
      step: step_name,
      outcome: outcome,
      attempt_id: attempt_id,
      actor: actor
    }

    %{
      run
      | state: next_state,
        attempts: run.attempts ++ [attempt],
        decisions: run.decisions ++ [decision]
    }
  end

  defp fetch_step(event) do
    case Map.get(event, :step) do
      step when is_atom(step) and not is_nil(step) -> {:ok, step}
      _other -> {:error, {:invalid_event, :step}}
    end
  end

  defp fetch_outcome(event) do
    case Map.get(event, :outcome) do
      outcome when is_atom(outcome) and not is_nil(outcome) -> {:ok, outcome}
      _other -> {:error, {:invalid_event, :outcome}}
    end
  end

  defp fetch_attempt_id(event) do
    case Map.get(event, :attempt_id) do
      attempt_id when is_binary(attempt_id) ->
        if String.trim(attempt_id) == "" do
          {:error, {:invalid_event, :attempt_id}}
        else
          {:ok, attempt_id}
        end

      _other ->
        {:error, {:invalid_event, :attempt_id}}
    end
  end

  defp fetch_actor(event) do
    case Map.get(event, :actor) do
      actor when is_map(actor) ->
        id = Map.get(actor, :id)
        kind = Map.get(actor, :kind)

        valid? =
          is_binary(id) and String.trim(id) != "" and
            (not Map.has_key?(actor, :kind) or (is_atom(kind) and not is_nil(kind)))

        if valid?, do: {:ok, actor}, else: {:error, {:invalid_event, :actor}}

      _other ->
        {:error, {:invalid_event, :actor}}
    end
  end
end
