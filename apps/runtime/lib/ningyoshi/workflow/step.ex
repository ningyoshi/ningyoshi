defmodule Ningyoshi.Workflow.Step do
  @moduledoc """
  A named step in a workflow definition.

  `capabilities` lists the capability requirements as maps with a non-empty
  string `name` and a positive integer `version`. `outcomes` maps each declared
  outcome name to the next step or stop state.
  """

  @enforce_keys [:name, :capabilities, :outcomes]
  defstruct [:name, :capabilities, :outcomes]

  @type t :: %__MODULE__{
          name: atom(),
          capabilities: [%{name: String.t(), version: pos_integer()}],
          outcomes: %{optional(atom()) => atom()}
        }
end
