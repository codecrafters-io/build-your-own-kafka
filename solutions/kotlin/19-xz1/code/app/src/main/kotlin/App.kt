import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.EOFException
import java.io.IOException
import java.net.InetSocketAddress
import java.net.ServerSocket

fun main(args: Array<String>) {
    val versions = byteArrayOf(0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0)
    ServerSocket().use { server ->
        server.reuseAddress = true
        server.bind(InetSocketAddress("127.0.0.1", 9092))
        while (true) {
            server.accept().use { client ->
                try {
                    val input = DataInputStream(client.getInputStream())
                    val output = DataOutputStream(client.getOutputStream())
                    while (true) {
                        val length = try { input.readInt() } catch (_: EOFException) { break }
                        if (length < 8 || length > 16 * 1024 * 1024) break
                        val request = input.readNBytes(length)
                        if (request.size != length) break
                        val version = (((request[2].toInt() and 255) shl 8) or (request[3].toInt() and 255)).toShort().toInt()
                        val body = if (version in 0..4) versions else byteArrayOf(0,35,1,0,0,0,0,0)
                        output.writeInt(4 + body.size)
                        output.write(request, 4, 4)
                        output.write(body)
                        output.flush()
                    }
                } catch (error: IOException) { System.err.println(error.message) }
            }
        }
    }
}
