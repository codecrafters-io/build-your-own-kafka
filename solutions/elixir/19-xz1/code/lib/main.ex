defmodule Broker do
  use Application

  def start(_type, _args) do
    Supervisor.start_link([{Task, fn -> listen() end}], strategy: :one_for_one)
  end

  def listen do
    {:ok, server} = :gen_tcp.listen(9092, [:binary, active: false, reuseaddr: true, packet: 4])
    accept(server)
  end

  defp accept(server) do
    {:ok, client} = :gen_tcp.accept(server)
    serve(client)
    :gen_tcp.close(client)
    accept(server)
  end

  defp serve(client) do
    case :gen_tcp.recv(client, 0) do
      {:ok, <<_key::signed-16, version::signed-16, correlation::binary-size(4), _rest::binary>>} ->
        body = if version in 0..4, do: <<0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0>>, else: <<0,35,1,0,0,0,0,0>>
        case :gen_tcp.send(client, correlation <> body) do
          :ok -> serve(client)
          {:error, _reason} -> :ok
        end
      _ -> :ok
    end
  end
end

defmodule CLI do
  def main(_args) do
    {:ok, _} = Application.ensure_all_started(:codecrafters_kafka)
    Process.sleep(:infinity)
  end
end
