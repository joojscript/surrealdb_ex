defmodule SurrealEx.LiveQueryTest do
  use ExUnit.Case, async: true

  alias SurrealEx.Socket

  test "routes live query notifications to the live receiver" do
    parent = self()

    task =
      Task.async(fn ->
        receive do
          message -> send(parent, {:initial_response, message})
        end
      end)

    {:reply, {:text, request}, state} =
      Socket.handle_cast(
        {"live", [table: "users", __receiver__: task, __live_receiver__: parent]},
        []
      )

    %{"id" => request_id} = Jason.decode!(request)

    {:ok, state} =
      Socket.handle_frame(
        {:text, Jason.encode!(%{"id" => request_id, "result" => "live-query-id"})},
        state
      )

    assert_receive {:initial_response, {:ok, %{"result" => "live-query-id"}}}

    {:ok, _state} =
      Socket.handle_frame(
        {:text,
         Jason.encode!(%{
           "id" => "live-query-id",
           "result" => %{"action" => "CREATE", "result" => %{"id" => "users:one"}}
         })},
        state
      )

    assert_receive {:live, %{"id" => "live-query-id", "result" => %{"action" => "CREATE"}}}
  end
end
