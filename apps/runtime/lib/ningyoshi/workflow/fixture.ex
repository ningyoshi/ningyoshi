defmodule Ningyoshi.Workflow.Fixture do
  @moduledoc """
  Fixed workflow definition used to exercise the domain model and first slice.

  The definition is plain data validated by `Ningyoshi.Workflow.validate/1`:
  implementation, independent review and human acceptance steps with declared
  outcomes, correction paths and terminal or paused stop states. No step name
  is treated specially by the domain code.
  """

  alias Ningyoshi.Workflow

  @spec feature() :: map()
  def feature do
    %{
      name: "feature",
      revision: "feature@1",
      start_step: :implement,
      inputs: %{},
      resource_aliases: %{},
      executor_preferences: %{},
      overridable: %{inputs: [], resource_aliases: [], executor_preferences: []},
      steps: [
        %{
          name: :implement,
          capabilities: [%{name: "coding", version: 1}],
          outcomes: %{implemented: :review, blocked: :pause}
        },
        %{
          name: :review,
          capabilities: [%{name: "code_review", version: 1}],
          outcomes: %{
            accepted: :acceptance,
            changes_requested: :implement,
            blocked: :pause
          }
        },
        %{
          name: :acceptance,
          capabilities: [%{name: "human_acceptance", version: 1}],
          outcomes: %{
            accepted: :complete,
            changes_requested: :implement,
            blocked: :pause
          }
        }
      ],
      stop_states: %{complete: :terminal, pause: :paused}
    }
  end

  @spec workflow() :: Workflow.t()
  def workflow do
    case Workflow.validate(feature()) do
      {:ok, workflow} ->
        workflow

      {:error, errors} ->
        raise ArgumentError, "invalid feature workflow fixture: #{inspect(errors)}"
    end
  end
end
