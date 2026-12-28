defmodule Ningyoshi.PlanTest do
  use ExUnit.Case, async: true

  alias Ningyoshi.Plan
  alias Ningyoshi.Workflow
  alias Ningyoshi.Workflow.Fixture

  defp definition(overrides \\ %{}) do
    Map.merge(
      %{
        name: "configurable",
        revision: "configurable@7",
        start_step: :implement,
        inputs: %{title: "base title", reviewer_note: "keep me"},
        resource_aliases: %{repository: "default/repo"},
        executor_preferences: %{review: "default-reviewer"},
        overridable: %{
          inputs: [:title, :branch],
          resource_aliases: [:repository],
          executor_preferences: [:implement, :review]
        },
        steps: [
          %{
            name: :implement,
            capabilities: [%{name: "coding", version: 1}],
            outcomes: %{implemented: :complete}
          }
        ],
        stop_states: %{complete: :terminal}
      },
      overrides
    )
  end

  defp profiles do
    [
      %{
        name: "acme",
        inputs: %{title: "acme title", branch: "acme-main"},
        resource_aliases: %{repository: "acme/repo"},
        executor_preferences: %{implement: "acme-coder"}
      },
      %{
        name: "other",
        inputs: %{title: "other title"}
      }
    ]
  end

  test "resolves the fixture definition and pins its revision" do
    assert {:ok,
            %Plan{
              revision: "feature@1",
              workflow: %Workflow{name: "feature"},
              inputs: %{},
              resource_aliases: %{},
              executor_preferences: %{},
              provenance: %{inputs: %{}, resource_aliases: %{}, executor_preferences: %{}}
            }} = Plan.resolve(Fixture.feature())

    assert {:ok, %Plan{revision: "feature@1"}} = Plan.resolve(Fixture.workflow())
  end

  test "records base values with their provenance" do
    assert {:ok, plan} = Plan.resolve(definition())

    assert plan.inputs == %{title: "base title", reviewer_note: "keep me"}
    assert plan.resource_aliases == %{repository: "default/repo"}
    assert plan.executor_preferences == %{review: "default-reviewer"}

    assert plan.provenance == %{
             inputs: %{title: :base, reviewer_note: :base},
             resource_aliases: %{repository: :base},
             executor_preferences: %{review: :base}
           }
  end

  test "applies base values, then the selected profile, then run overrides" do
    assert {:ok, plan} =
             Plan.resolve(definition(),
               profiles: profiles(),
               profile: "acme",
               overrides: %{
                 inputs: %{title: "run title"},
                 resource_aliases: %{repository: "run/repo"}
               }
             )

    assert plan.inputs == %{title: "run title", reviewer_note: "keep me", branch: "acme-main"}
    assert plan.resource_aliases == %{repository: "run/repo"}
    assert plan.executor_preferences == %{review: "default-reviewer", implement: "acme-coder"}

    assert plan.provenance == %{
             inputs: %{title: :run, reviewer_note: :base, branch: {:profile, "acme"}},
             resource_aliases: %{repository: :run},
             executor_preferences: %{review: :base, implement: {:profile, "acme"}}
           }
  end

  test "rejects unsupported run overrides" do
    assert {:error, errors} =
             Plan.resolve(definition(),
               overrides: %{
                 inputs: %{undeclared: true},
                 resource_aliases: %{other_repo: "x"},
                 executor_preferences: %{acceptance: "human"}
               }
             )

    assert {:unsupported_override, :inputs, :undeclared} in errors
    assert {:unsupported_override, :resource_aliases, :other_repo} in errors
    assert {:unsupported_override, :executor_preferences, :acceptance} in errors
  end

  test "rejects unsupported profile overrides" do
    profiles = [%{name: "acme", inputs: %{undeclared: true}}]

    assert {:error, errors} =
             Plan.resolve(definition(), profiles: profiles, profile: "acme")

    assert {:unsupported_override, :inputs, :undeclared} in errors
  end

  test "rejects an unknown profile" do
    assert {:error, errors} =
             Plan.resolve(definition(), profiles: profiles(), profile: "missing")

    assert {:unknown_profile, "missing"} in errors
  end

  test "rejects ambiguous profiles" do
    profiles = profiles() ++ [%{name: "acme", inputs: %{title: "second acme"}}]

    assert {:error, errors} =
             Plan.resolve(definition(), profiles: profiles, profile: "acme")

    assert {:ambiguous_profile, "acme"} in errors
  end

  test "rejects unknown override categories and invalid shapes" do
    assert {:error, errors} =
             Plan.resolve(definition(), overrides: %{unknown: %{title: "x"}})

    assert {:unknown_override_category, :unknown} in errors

    assert {:error, errors} =
             Plan.resolve(definition(), overrides: %{inputs: [:title]})

    assert {:invalid_field, {:overrides, :inputs}} in errors

    assert {:error, errors} =
             Plan.resolve(definition(), profiles: [:not_a_profile])

    assert {:invalid_profile, :not_a_map} in errors
  end

  test "validates resolved values and provenance against base values and allowed overrides" do
    assert {:ok, plan} = Plan.resolve(definition())
    assert {:ok, ^plan} = Plan.validate(plan)

    forged_input = %{
      plan
      | inputs: Map.put(plan.inputs, :undeclared, "injected"),
        provenance: put_in(plan.provenance, [:inputs, :undeclared], :run)
    }

    assert {:error, errors} = Plan.validate(forged_input)
    assert {:unsupported_override, :inputs, :undeclared} in errors

    forged_alias = %{
      plan
      | resource_aliases: Map.put(plan.resource_aliases, :other_repo, "injected"),
        provenance: put_in(plan.provenance, [:resource_aliases, :other_repo], {:profile, "acme"})
    }

    assert {:error, errors} = Plan.validate(forged_alias)
    assert {:unsupported_override, :resource_aliases, :other_repo} in errors

    tampered_base = %{plan | inputs: Map.put(plan.inputs, :title, "tampered")}
    assert {:error, errors} = Plan.validate(tampered_base)
    assert {:invalid_provenance, :inputs, :title} in errors

    missing_base = %{plan | inputs: Map.delete(plan.inputs, :reviewer_note)}
    assert {:error, errors} = Plan.validate(missing_base)
    assert {:missing_resolved_value, :inputs, :reviewer_note} in errors

    missing_provenance = %{
      plan
      | provenance: update_in(plan.provenance, [:inputs], &Map.delete(&1, :title))
    }

    assert {:error, errors} = Plan.validate(missing_provenance)
    assert {:invalid_provenance, :inputs, :title} in errors

    invalid_source = %{
      plan
      | provenance: put_in(plan.provenance, [:inputs, :title], :other)
    }

    assert {:error, errors} = Plan.validate(invalid_source)
    assert {:invalid_provenance, :inputs, :title} in errors

    assert {:ok, overridden} =
             Plan.resolve(definition(),
               profiles: [%{name: "acme", inputs: %{branch: "acme-main"}}],
               profile: "acme",
               overrides: %{inputs: %{title: "run title"}}
             )

    assert {:ok, ^overridden} = Plan.validate(overridden)
  end

  test "revalidates workflow structs at the plan boundary" do
    workflow = Fixture.workflow()
    invalid = %{workflow | start_step: :missing}

    assert {:error, errors} = Plan.resolve(invalid)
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

    assert {:error, errors} = Plan.resolve(invalid_target)
    assert {:unknown_transition_target, :implement, :implemented, :missing} in errors
  end

  test "rejects an invalid workflow definition before resolution" do
    assert {:error, errors} = Plan.resolve(definition(%{start_step: :missing}))
    assert {:unknown_start_step, :missing} in errors
  end
end
