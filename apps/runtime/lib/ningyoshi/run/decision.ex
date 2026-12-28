defmodule Ningyoshi.Run.Decision do
  @moduledoc """
  Ordered record of an accepted workflow outcome and the attempt that produced it.
  """

  @enforce_keys [:step, :outcome, :attempt_id, :actor]
  defstruct [:step, :outcome, :attempt_id, :actor]

  @type t :: %__MODULE__{
          step: atom(),
          outcome: atom(),
          attempt_id: String.t(),
          actor: map()
        }
end
