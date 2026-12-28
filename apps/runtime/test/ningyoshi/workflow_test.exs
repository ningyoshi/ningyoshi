defmodule Ningyoshi.WorkflowTest do
  use ExUnit.Case, async: true

  alias Ningyoshi.Workflow
  alias Ningyoshi.Workflow.Fixture
  alias Ningyoshi.Workflow.Step

  defp definition(overrides \\ %{}) do
    Map.merge(
      %{
        name: "tiny",
        revision: "tiny@1",
        start_step: :implement,
        inputs: %{title: "Change"},
        steps: [
          %{
            name: :implement,
            capabilities: [%{name: "coding", version: 1}],
            outcomes: %{implemented: :review, blocked: :pause}
          },
          %{
            name: :review,
            capabilities: [%{name: "code_review", version: 1}],
            outcomes: %{accepted: :complete, changes_requested: :implement, blocked: :pause}
          }
        ],
        stop_states: %{complete: :terminal, pause: :paused}
      },
      overrides
    )
  end

  test "validates a definition into structs" do
    assert {:ok,
            %Workflow{
              name: "tiny",
              revision: "tiny@1",
              start_step: :implement,
              inputs: %{title: "Change"},
              resource_aliases: %{},
              executor_preferences: %{},
              stop_states: %{complete: :terminal, pause: :paused},
              overridable: %{inputs: [], resource_aliases: [], executor_preferences: []}
            } = workflow} = Workflow.validate(definition())

    assert %Step{
             name: :implement,
             capabilities: [%{name: "coding", version: 1}],
             outcomes: %{implemented: :review, blocked: :pause}
           } = workflow.steps[:implement]

    assert %Step{name: :review} = workflow.steps[:review]
  end

  test "rejects a definition that is not a map" do
    assert {:error, [{:invalid_field, :definition}]} = Workflow.validate([:not_a_map])
  end

  test "rejects missing or invalid identity fields" do
    assert {:error, errors} = Workflow.validate(Map.delete(definition(), :name))
    assert {:missing_field, :name} in errors

    assert {:error, errors} = Workflow.validate(definition(%{revision: "  "}))
    assert {:invalid_field, :revision} in errors

    assert {:error, errors} = Workflow.validate(definition(%{start_step: nil}))
    assert {:missing_field, :start_step} in errors
  end

  test "rejects workflows without steps" do
    assert {:error, errors} = Workflow.validate(definition(%{steps: []}))
    assert {:invalid_field, :steps} in errors
  end

  test "rejects duplicate step names" do
    duplicate = %{
      name: :implement,
      capabilities: [],
      outcomes: %{blocked: :pause}
    }

    assert {:error, errors} =
             Workflow.validate(
               definition(%{
                 steps: [hd(definition().steps), duplicate, List.last(definition().steps)]
               })
             )

    assert {:duplicate_step, :implement} in errors
  end

  test "rejects an unknown start step" do
    assert {:error, errors} = Workflow.validate(definition(%{start_step: :missing}))
    assert {:unknown_start_step, :missing} in errors
  end

  test "rejects unknown transition targets" do
    steps = [
      %{name: :implement, capabilities: [], outcomes: %{implemented: :missing, blocked: :pause}}
    ]

    assert {:error, errors} = Workflow.validate(definition(%{steps: steps}))
    assert {:unknown_transition_target, :implement, :implemented, :missing} in errors
  end

  test "rejects a target that is both a step and a stop state" do
    assert {:error, errors} =
             Workflow.validate(
               definition(%{stop_states: %{complete: :terminal, review: :paused}})
             )

    assert {:ambiguous_target, :review} in errors
  end

  test "rejects invalid stop states" do
    assert {:error, errors} = Workflow.validate(definition(%{stop_states: %{complete: :done}}))
    assert {:invalid_stop_state, :complete} in errors

    assert {:error, errors} = Workflow.validate(definition(%{stop_states: %{}}))
    assert {:invalid_field, :stop_states} in errors
  end

  test "rejects invalid capability requirements" do
    steps = [
      %{
        name: :implement,
        capabilities: [%{name: "coding", version: 0}],
        outcomes: %{implemented: :complete}
      }
    ]

    assert {:error, errors} =
             Workflow.validate(definition(%{steps: steps, stop_states: %{complete: :terminal}}))

    assert {:invalid_capability, :implement, {:invalid_field, :version}} in errors

    steps = [
      %{
        name: :implement,
        capabilities: [%{name: "coding", version: 1}, %{name: "coding", version: 2}],
        outcomes: %{implemented: :complete}
      }
    ]

    assert {:error, errors} =
             Workflow.validate(definition(%{steps: steps, stop_states: %{complete: :terminal}}))

    assert {:duplicate_capability, :implement, "coding"} in errors

    steps = [
      %{name: :implement, capabilities: :not_a_list, outcomes: %{implemented: :complete}}
    ]

    assert {:error, errors} =
             Workflow.validate(definition(%{steps: steps, stop_states: %{complete: :terminal}}))

    assert {:invalid_field, {:step, :implement, :capabilities}} in errors
  end

  test "rejects invalid step outcomes" do
    steps = [%{name: :implement, capabilities: [], outcomes: %{}}]

    assert {:error, errors} = Workflow.validate(definition(%{steps: steps}))
    assert {:invalid_field, {:step, :implement, :outcomes}} in errors
  end

  test "rejects invalid overridable declarations" do
    assert {:error, errors} =
             Workflow.validate(definition(%{overridable: %{other: [:x]}}))

    assert {:unknown_override_category, :other} in errors

    assert {:error, errors} =
             Workflow.validate(definition(%{overridable: %{inputs: :title}}))

    assert {:invalid_field, {:overridable, :inputs}} in errors

    assert {:error, errors} =
             Workflow.validate(definition(%{overridable: %{inputs: [:title, :title]}}))

    assert {:duplicate_override_key, :inputs, :title} in errors
  end

  test "rejects non-map base values" do
    assert {:error, errors} = Workflow.validate(definition(%{inputs: [:title]}))
    assert {:invalid_field, :inputs} in errors
  end

  test "revalidates workflow structs passed directly" do
    workflow = Fixture.workflow()
    assert {:ok, ^workflow} = Workflow.validate(workflow)

    invalid = %{workflow | start_step: :missing}
    assert {:error, errors} = Workflow.validate(invalid)
    assert {:unknown_start_step, :missing} in errors

    invalid_target = %{
      workflow
      | steps: %{
          workflow.steps
          | implement: %{
              workflow.steps.implement
              | outcomes: %{implemented: :missing, blocked: :pause}
            }
        }
    }

    assert {:error, errors} = Workflow.validate(invalid_target)
    assert {:unknown_transition_target, :implement, :implemented, :missing} in errors
  end

  test "validates the feature fixture workflow" do
    data = Fixture.feature()
    assert {:ok, workflow} = Workflow.validate(data)
    assert workflow == Fixture.workflow()
    assert workflow.name == "feature"
    assert workflow.start_step == :implement
    assert Map.keys(workflow.steps) |> Enum.sort() == [:acceptance, :implement, :review]
    assert workflow.stop_states == %{complete: :terminal, pause: :paused}

    assert workflow.steps[:implement].capabilities == [%{name: "coding", version: 1}]
    assert workflow.steps[:implement].outcomes == %{implemented: :review, blocked: :pause}

    assert workflow.steps[:review].capabilities == [%{name: "code_review", version: 1}]

    assert workflow.steps[:review].outcomes == %{
             accepted: :acceptance,
             changes_requested: :implement,
             blocked: :pause
           }

    assert workflow.steps[:acceptance].capabilities == [%{name: "human_acceptance", version: 1}]

    assert workflow.steps[:acceptance].outcomes == %{
             accepted: :complete,
             changes_requested: :implement,
             blocked: :pause
           }
  end
end
