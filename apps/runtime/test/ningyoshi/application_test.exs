defmodule Ningyoshi.ApplicationTest do
  use ExUnit.Case, async: false

  import ExUnit.CaptureLog

  @tag :otp_application
  test "starts and stops the root supervisor with the application" do
    on_exit(fn -> Application.ensure_all_started(:ningyoshi) end)

    assert is_pid(Process.whereis(Ningyoshi.Supervisor))

    capture_log(fn ->
      assert :ok = Application.stop(:ningyoshi)
    end)

    assert Process.whereis(Ningyoshi.Supervisor) == nil

    capture_log(fn ->
      assert {:ok, _applications} = Application.ensure_all_started(:ningyoshi)
    end)

    assert is_pid(Process.whereis(Ningyoshi.Supervisor))
  end
end
