defmodule Ningyoshi.RunTest do
  use ExUnit.Case, async: true

  alias Ningyoshi.Plan
  alias Ningyoshi.ResourceBinding
  alias Ningyoshi.Run

  defp plan do
    assert {:ok, plan} = Plan.resolve(Ningyoshi.Workflow.Fixture.feature())
    plan
  end

  defp attrs(overrides \\ %{}) do
    Map.merge(
      %{
        installation_id: "local-installation",
        id: "run-1",
        principal: %{id: "maintainer", kind: :human},
        task: %{id: "task-1", title: "Change the thing", payload: %{files: ["lib/a.ex"]}}
      },
      overrides
    )
  end

  defp binding(alias_name, namespace, kind, id, operations \\ [:read]) do
    %{
      alias: alias_name,
      resource: %{namespace: namespace, kind: kind, id: id},
      operations: operations
    }
  end

  test "creates a run with zero bindings and no project or repository" do
    resolved_plan = plan()
    task = attrs().task

    assert {:ok,
            %Run{
              plan: ^resolved_plan,
              installation_id: "local-installation",
              id: "run-1",
              principal: %{id: "maintainer", kind: :human},
              task: ^task,
              bindings: [],
              decisions: [],
              attempts: [],
              state: {:active, :implement}
            } = run} = Run.new(resolved_plan, attrs())

    assert {run.installation_id, run.id} == {"local-installation", "run-1"}
  end

  test "rejects a resolved plan whose allowed overrides were bypassed" do
    valid_plan = plan()

    forged_plan = %{
      valid_plan
      | inputs: Map.put(valid_plan.inputs, :undeclared, "injected"),
        provenance: put_in(valid_plan.provenance, [:inputs, :undeclared], :run)
    }

    assert {:error, errors} = Run.new(forged_plan, attrs())
    assert {:unsupported_override, :inputs, :undeclared} in errors
  end

  test "rejects a plan whose workflow struct is invalid" do
    valid_plan = plan()
    invalid_plan = %{valid_plan | workflow: %{valid_plan.workflow | start_step: :missing}}

    assert {:error, errors} = Run.new(invalid_plan, attrs())
    assert {:unknown_start_step, :missing} in errors
  end

  test "supports one binding" do
    bindings = [binding(:repository, "github.com", :repository, "acme/app", [:read, :write])]

    assert {:ok, %Run{bindings: [%ResourceBinding{alias: :repository}]}} =
             Run.new(plan(), attrs(%{bindings: bindings}))
  end

  test "supports several bindings across namespaces" do
    bindings = [
      binding(:thread, "chat.example", :message_thread, "C-1"),
      binding(:repository, "github.com", :repository, "acme/app"),
      binding(:database, "postgres.example", :database, "main")
    ]

    assert {:ok, %Run{bindings: [thread, repository, database]}} =
             Run.new(plan(), attrs(%{bindings: bindings}))

    assert Enum.map([thread, repository, database], & &1.alias) == [
             :thread,
             :repository,
             :database
           ]

    assert thread.resource == %{namespace: "chat.example", kind: :message_thread, id: "C-1"}
    assert repository.resource == %{namespace: "github.com", kind: :repository, id: "acme/app"}
    assert database.resource == %{namespace: "postgres.example", kind: :database, id: "main"}
  end

  test "accepts prebuilt resource binding structs" do
    assert {:ok, %ResourceBinding{alias: :repository} = binding} =
             ResourceBinding.new(binding(:repository, "github.com", :repository, "acme/app"))

    assert {:ok, %Run{bindings: [^binding]}} =
             Run.new(plan(), attrs(%{bindings: [binding]}))
  end

  test "rejects duplicate binding aliases" do
    bindings = [
      binding(:repository, "github.com", :repository, "acme/app"),
      binding(:repository, "gitlab.example", :repository, "acme/other")
    ]

    assert {:error, errors} = Run.new(plan(), attrs(%{bindings: bindings}))
    assert {:duplicate_binding_alias, :repository} in errors
  end

  test "rejects invalid bindings" do
    missing_namespace = %{
      alias: :repository,
      resource: %{kind: :repository, id: "acme/app"},
      operations: [:read]
    }

    assert {:error, errors} = Run.new(plan(), attrs(%{bindings: [missing_namespace]}))
    assert {:invalid_binding, {:invalid_field, {:resource, :namespace}}} in errors

    assert {:error, errors} = Run.new(plan(), attrs(%{bindings: [:not_a_binding]}))
    assert {:invalid_binding, {:invalid_field, :binding}} in errors

    assert {:error, errors} = Run.new(plan(), attrs(%{bindings: :not_a_list}))
    assert {:invalid_field, :bindings} in errors
  end

  test "rejects missing or invalid required fields" do
    assert {:error, errors} = Run.new(plan(), Map.delete(attrs(), :installation_id))
    assert {:missing_field, :installation_id} in errors

    assert {:error, errors} = Run.new(plan(), attrs(%{installation_id: " "}))
    assert {:invalid_field, :installation_id} in errors

    assert {:error, errors} = Run.new(plan(), attrs(%{id: nil}))
    assert {:missing_field, :id} in errors

    assert {:error, errors} = Run.new(plan(), Map.delete(attrs(), :principal))
    assert {:missing_field, :principal} in errors

    assert {:error, errors} = Run.new(plan(), attrs(%{principal: %{kind: :human}}))
    assert {:invalid_field, :principal} in errors

    assert {:error, errors} = Run.new(plan(), Map.delete(attrs(), :task))
    assert {:missing_field, :task} in errors

    assert {:error, errors} = Run.new(plan(), attrs(%{task: %{}}))
    assert {:invalid_field, :task} in errors

    assert {:error, errors} = Run.new(plan(), attrs(%{task: "not a snapshot"}))
    assert {:invalid_field, :task} in errors
  end

  test "keeps the resolved workflow revision and inputs only in the bound plan" do
    definition = %{
      Ningyoshi.Workflow.Fixture.feature()
      | name: "with-inputs",
        revision: "with-inputs@4",
        inputs: %{title: "Base"},
        overridable: %{inputs: [:title], resource_aliases: [], executor_preferences: []}
    }

    assert {:ok, plan} = Plan.resolve(definition, overrides: %{inputs: %{title: "Run"}})

    assert {:ok, %Run{plan: ^plan} = run} = Run.new(plan, attrs())
    assert run.plan.revision == "with-inputs@4"
    assert run.plan.inputs == %{title: "Run"}
    refute Map.has_key?(run, :workflow_revision)
    refute Map.has_key?(run, :inputs)
  end
end
