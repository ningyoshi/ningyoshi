defmodule Ningyoshi.ResourceBindingTest do
  use ExUnit.Case, async: true

  alias Ningyoshi.ResourceBinding

  test "builds a binding with a namespaced resource identity" do
    assert {:ok,
            %ResourceBinding{
              alias: :repository,
              resource: %{
                namespace: "github.com",
                kind: :repository,
                id: "acme/app"
              },
              pinned_input: %{revision: "abc123"},
              operations: [:read, :write]
            }} =
             ResourceBinding.new(%{
               alias: :repository,
               resource: %{
                 namespace: "github.com",
                 kind: :repository,
                 id: "acme/app"
               },
               pinned_input: %{revision: "abc123"},
               operations: [:read, :write]
             })
  end

  test "pinned input is optional" do
    assert {:ok, %ResourceBinding{pinned_input: nil}} =
             ResourceBinding.new(%{
               alias: :thread,
               resource: %{namespace: "chat.example", kind: :message_thread, id: "C-1"},
               operations: [:read]
             })
  end

  test "rejects invalid aliases and resource identities" do
    valid = %{
      alias: :repository,
      resource: %{namespace: "github.com", kind: :repository, id: "acme/app"},
      operations: [:read]
    }

    assert {:error, errors} = ResourceBinding.new(Map.delete(valid, :alias))
    assert {:missing_field, :alias} in errors

    assert {:error, errors} = ResourceBinding.new(%{valid | alias: "repository"})
    assert {:invalid_field, :alias} in errors

    assert {:error, errors} = ResourceBinding.new(%{valid | resource: "repo"})
    assert {:invalid_field, :resource} in errors

    assert {:error, errors} =
             ResourceBinding.new(%{valid | resource: %{kind: :repository, id: "acme/app"}})

    assert {:invalid_field, {:resource, :namespace}} in errors

    assert {:error, errors} =
             ResourceBinding.new(%{valid | resource: %{namespace: "github.com", id: "acme/app"}})

    assert {:invalid_field, {:resource, :kind}} in errors

    assert {:error, errors} =
             ResourceBinding.new(%{
               valid
               | resource: %{namespace: "github.com", kind: :repository}
             })

    assert {:invalid_field, {:resource, :id}} in errors
  end

  test "requires a non-empty list of unique operations" do
    valid = %{
      alias: :repository,
      resource: %{namespace: "github.com", kind: :repository, id: "acme/app"},
      operations: [:read]
    }

    assert {:error, errors} = ResourceBinding.new(%{valid | operations: []})
    assert {:invalid_field, :operations} in errors

    assert {:error, errors} = ResourceBinding.new(%{valid | operations: ["read"]})
    assert {:invalid_field, :operations} in errors

    assert {:error, errors} = ResourceBinding.new(%{valid | operations: [:read, :read]})
    assert {:duplicate_operation, :read} in errors
  end

  test "rejects non-map input" do
    assert {:error, [{:invalid_field, :binding}]} = ResourceBinding.new("repository")
  end
end
