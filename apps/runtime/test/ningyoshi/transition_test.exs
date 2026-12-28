defmodule Ningyoshi.TransitionTest do
  use ExUnit.Case, async: true

  alias Ningyoshi.Plan
  alias Ningyoshi.Run
  alias Ningyoshi.Run.Attempt
  alias Ningyoshi.Run.Decision
  alias Ningyoshi.Transition
  alias Ningyoshi.Workflow.Fixture

  defp plan(definition \\ Fixture.feature()) do
    assert {:ok, plan} = Plan.resolve(definition)
    plan
  end

  defp run(plan) do
    assert {:ok, run} =
             Run.new(plan, %{
               installation_id: "local-installation",
               id: "run-1",
               principal: %{id: "maintainer", kind: :human},
               task: %{id: "task-1", title: "Change the thing"}
             })

    run
  end

  defp event(step, outcome, attempt_id \\ "attempt-1", actor \\ %{id: "coder", kind: :executor}) do
    %{step: step, outcome: outcome, attempt_id: attempt_id, actor: actor}
  end

  defp apply!(run, plan, event) do
    assert {:ok, updated} = Transition.apply(run, plan, event)
    updated
  end

  test "walks implementation, independent review and human acceptance to completion" do
    plan = plan()
    run = run(plan)
    assert run.state == {:active, :implement}

    run = apply!(run, plan, event(:implement, :implemented, "attempt-1"))

    assert run.state == {:active, :review}

    assert run.attempts == [
             %Attempt{id: "attempt-1", step: :implement, outcome: :implemented}
           ]

    assert run.decisions == [
             %Decision{
               step: :implement,
               outcome: :implemented,
               attempt_id: "attempt-1",
               actor: %{id: "coder", kind: :executor}
             }
           ]

    run =
      apply!(
        run,
        plan,
        event(:review, :accepted, "attempt-2", %{id: "reviewer", kind: :executor})
      )

    assert run.state == {:active, :acceptance}

    run =
      apply!(
        run,
        plan,
        event(:acceptance, :accepted, "attempt-3", %{id: "maintainer", kind: :human})
      )

    assert run.state == {:stopped, :complete}

    assert Enum.map(run.attempts, &{&1.id, &1.step, &1.outcome}) == [
             {"attempt-1", :implement, :implemented},
             {"attempt-2", :review, :accepted},
             {"attempt-3", :acceptance, :accepted}
           ]

    assert Enum.map(run.decisions, &{&1.step, &1.outcome, &1.attempt_id, &1.actor.id}) == [
             {:implement, :implemented, "attempt-1", "coder"},
             {:review, :accepted, "attempt-2", "reviewer"},
             {:acceptance, :accepted, "attempt-3", "maintainer"}
           ]
  end

  test "supports correction paths from review and human acceptance" do
    plan = plan()
    run = run(plan)

    run = apply!(run, plan, event(:implement, :implemented, "attempt-1"))
    run = apply!(run, plan, event(:review, :changes_requested, "attempt-2"))

    assert run.state == {:active, :implement}

    run = apply!(run, plan, event(:implement, :implemented, "attempt-3"))
    run = apply!(run, plan, event(:review, :accepted, "attempt-4"))

    assert run.state == {:active, :acceptance}

    run = apply!(run, plan, event(:acceptance, :changes_requested, "attempt-5"))
    assert run.state == {:active, :implement}
    assert length(run.decisions) == 5
    assert length(run.attempts) == 5

    run = apply!(run, plan, event(:implement, :implemented, "attempt-6"))
    run = apply!(run, plan, event(:review, :accepted, "attempt-7"))
    run = apply!(run, plan, event(:acceptance, :accepted, "attempt-8"))

    assert run.state == {:stopped, :complete}
    assert length(run.decisions) == 8
  end

  test "pauses on a blocked outcome and refuses further transitions" do
    plan = plan()
    run = run(plan)

    paused = apply!(run, plan, event(:implement, :blocked, "attempt-1"))
    assert paused.state == {:stopped, :pause}
    assert length(paused.attempts) == 1

    assert {:error, {:run_stopped, :pause}} =
             Transition.apply(paused, plan, event(:implement, :implemented, "attempt-2"))

    assert paused.state == {:stopped, :pause}
    assert length(paused.decisions) == 1
  end

  test "terminal completion refuses further transitions" do
    plan = plan()
    run = run(plan)

    run = apply!(run, plan, event(:implement, :implemented, "attempt-1"))
    run = apply!(run, plan, event(:review, :accepted, "attempt-2"))
    run = apply!(run, plan, event(:acceptance, :accepted, "attempt-3"))

    assert {:error, {:run_stopped, :complete}} =
             Transition.apply(run, plan, event(:implement, :implemented, "attempt-4"))
  end

  test "rejects an undeclared outcome and leaves the run unchanged" do
    plan = plan()
    run = run(plan)

    assert {:error, {:undeclared_outcome, :implement, :accepted}} =
             Transition.apply(run, plan, event(:implement, :accepted, "attempt-1"))

    assert run.state == {:active, :implement}
    assert run.decisions == []
    assert run.attempts == []
  end

  test "rejects an event for an inactive step" do
    plan = plan()
    run = run(plan)

    assert {:error, {:inactive_step, :implement, :review}} =
             Transition.apply(run, plan, event(:review, :accepted, "attempt-1"))

    assert run.state == {:active, :implement}
    assert run.decisions == []
  end

  test "rejects a duplicate attempt ID" do
    plan = plan()
    run = run(plan)
    run = apply!(run, plan, event(:implement, :implemented, "attempt-1"))

    assert {:error, {:duplicate_attempt, "attempt-1"}} =
             Transition.apply(run, plan, event(:review, :accepted, "attempt-1"))

    assert run.state == {:active, :review}
    assert length(run.decisions) == 1
    assert length(run.attempts) == 1
  end

  test "rejects a plan pinned to a different workflow revision" do
    plan = plan()
    run = run(plan)

    other_plan = plan(Map.put(Fixture.feature(), :revision, "feature@2"))

    assert {:error, {:plan_mismatch, "feature@1", "feature@2"}} =
             Transition.apply(run, other_plan, event(:implement, :implemented, "attempt-1"))

    assert run.state == {:active, :implement}
  end

  test "rejects a different resolved plan with the same workflow revision" do
    plan_a = plan()
    run = run(plan_a)
    assert plan_a.revision == "feature@1"

    [implement | rest] = Fixture.feature().steps

    definition_b = %{
      Fixture.feature()
      | steps: [%{implement | outcomes: %{implemented: :complete, blocked: :pause}} | rest]
    }

    plan_b = plan(definition_b)
    assert plan_b.revision == plan_a.revision
    refute plan_b.workflow == plan_a.workflow

    assert {:error, {:plan_mismatch, "feature@1", "feature@1"}} =
             Transition.apply(run, plan_b, event(:implement, :implemented, "attempt-1"))

    assert run.state == {:active, :implement}
    assert run.decisions == []
    assert run.attempts == []
  end

  test "rejects malformed events" do
    plan = plan()
    run = run(plan)

    assert {:error, {:invalid_event, :not_a_map}} =
             Transition.apply(run, plan, "not an event")

    assert {:error, {:invalid_event, :attempt_id}} =
             Transition.apply(run, plan, %{event(:implement, :implemented) | attempt_id: " "})

    assert {:error, {:invalid_event, :attempt_id}} =
             Transition.apply(run, plan, Map.delete(event(:implement, :implemented), :attempt_id))

    assert {:error, {:invalid_event, :actor}} =
             Transition.apply(run, plan, %{
               event(:implement, :implemented)
               | actor: %{kind: :human}
             })

    assert {:error, {:invalid_event, :step}} =
             Transition.apply(run, plan, %{event(:implement, :implemented) | step: "implement"})

    assert {:error, {:invalid_event, :outcome}} =
             Transition.apply(run, plan, Map.delete(event(:implement, :implemented), :outcome))

    assert run.decisions == []
    assert run.attempts == []
  end

  test "evaluates a workflow without a review step as plain data" do
    definition = %{
      name: "direct",
      revision: "direct@1",
      start_step: :implement,
      inputs: %{},
      resource_aliases: %{},
      executor_preferences: %{},
      overridable: %{inputs: [], resource_aliases: [], executor_preferences: []},
      steps: [
        %{
          name: :implement,
          capabilities: [%{name: "coding", version: 1}],
          outcomes: %{implemented: :complete, blocked: :pause}
        }
      ],
      stop_states: %{complete: :terminal, pause: :paused}
    }

    plan = plan(definition)
    run = run(plan)
    run = apply!(run, plan, event(:implement, :implemented, "attempt-1"))

    assert run.state == {:stopped, :complete}
    assert [%Decision{step: :implement, outcome: :implemented}] = run.decisions
  end

  test "evaluates a workflow with multiple review steps as plain data" do
    definition = %{
      name: "double-review",
      revision: "double-review@1",
      start_step: :implement,
      inputs: %{},
      resource_aliases: %{},
      executor_preferences: %{},
      overridable: %{inputs: [], resource_aliases: [], executor_preferences: []},
      steps: [
        %{
          name: :implement,
          capabilities: [%{name: "coding", version: 1}],
          outcomes: %{implemented: :review_one, blocked: :pause}
        },
        %{
          name: :review_one,
          capabilities: [%{name: "code_review", version: 1}],
          outcomes: %{
            accepted: :review_two,
            changes_requested: :implement,
            blocked: :pause
          }
        },
        %{
          name: :review_two,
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

    plan = plan(definition)
    run = run(plan)

    run = apply!(run, plan, event(:implement, :implemented, "attempt-1"))
    run = apply!(run, plan, event(:review_one, :accepted, "attempt-2"))
    run = apply!(run, plan, event(:review_two, :changes_requested, "attempt-3"))
    assert run.state == {:active, :implement}

    run = apply!(run, plan, event(:implement, :implemented, "attempt-4"))
    run = apply!(run, plan, event(:review_one, :accepted, "attempt-5"))
    run = apply!(run, plan, event(:review_two, :accepted, "attempt-6"))
    assert run.state == {:active, :acceptance}

    run = apply!(run, plan, event(:acceptance, :accepted, "attempt-7"))
    assert run.state == {:stopped, :complete}
    assert length(run.decisions) == 7
    assert length(run.attempts) == 7
  end
end
