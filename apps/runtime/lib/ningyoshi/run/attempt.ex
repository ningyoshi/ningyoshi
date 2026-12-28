defmodule Ningyoshi.Run.Attempt do
  @moduledoc """
  Recorded attempt of a workflow step and its committed outcome.
  """

  @enforce_keys [:id, :step, :outcome]
  defstruct [:id, :step, :outcome]

  @type t :: %__MODULE__{
          id: String.t(),
          step: atom(),
          outcome: atom()
        }
end
