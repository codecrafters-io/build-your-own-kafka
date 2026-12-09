package codecrafters_kafka

import java.io.{DataInputStream, DataOutputStream, EOFException, IOException}
import java.net.{InetSocketAddress, ServerSocket}

object Main {
  def main(args: Array[String]): Unit = {
    val versions = Array[Byte](0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0)
    val server = new ServerSocket()
    server.setReuseAddress(true)
    server.bind(new InetSocketAddress("127.0.0.1", 9092))
    while (true) {
      val client = server.accept()
      try {
        val input = new DataInputStream(client.getInputStream)
        val output = new DataOutputStream(client.getOutputStream)
        var active = true
        while (active) {
          val length = try input.readInt() catch { case _: EOFException => -1 }
          if (length < 8 || length > 16 * 1024 * 1024) active = false
          else {
            val request = input.readNBytes(length)
            if (request.length != length) active = false
            else {
              val version = (((request(2) & 255) << 8) | (request(3) & 255)).toShort.toInt
              val body = if (version >= 0 && version <= 4) versions else Array[Byte](0,35,1,0,0,0,0,0)
              output.writeInt(4 + body.length)
              output.write(request, 4, 4)
              output.write(body)
              output.flush()
            }
          }
        }
      } catch { case error: IOException => System.err.println(error.getMessage) }
      finally client.close()
    }
  }
}
