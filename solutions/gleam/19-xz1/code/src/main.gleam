import gleam/bit_array
import gleam/bytes_tree
import gleam/erlang/process
import gleam/option.{None}
import glisten

fn frames(buffer, connection) {
  case buffer {
    <<size:32, _:bytes>> if size < 8 || size > 16_777_216 -> Error(Nil)
    <<size:32, request:bytes-size(size), rest:bytes>> -> {
      let assert <<_key:16, version:16, correlation:bytes-size(4), _:bytes>> = request
      let body = case version <= 4 {
        True -> <<0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0>>
        False -> <<0,35,1,0,0,0,0,0>>
      }
      let length = 4 + bit_array.byte_size(body)
      let response = <<length:32, correlation:bits, body:bits>>
      case glisten.send(connection, bytes_tree.from_bit_array(response)) {
        Ok(_) -> frames(rest, connection)
        Error(_) -> Error(Nil)
      }
    }
    _ -> Ok(buffer)
  }
}

pub fn main() {
  let assert Ok(_) =
    glisten.new(fn(_connection) { #(<<>>, None) }, fn(buffer, message, connection) {
      case message {
        glisten.Packet(chunk) -> {
          case frames(<<buffer:bits, chunk:bits>>, connection) {
            Ok(remaining) -> glisten.continue(remaining)
            Error(_) -> glisten.stop()
          }
        }
        glisten.User(_) -> glisten.continue(buffer)
      }
    })
    |> glisten.start(9092)
  process.sleep_forever()
}
