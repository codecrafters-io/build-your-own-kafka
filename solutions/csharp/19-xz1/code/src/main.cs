using System.Buffers.Binary;
using System.Net;
using System.Net.Sockets;

byte[] versions = [0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0];
var server = new TcpListener(IPAddress.Loopback, 9092);
server.Server.SetSocketOption(SocketOptionLevel.Socket, SocketOptionName.ReuseAddress, true);
server.Start();
while (true) {
    using var client = server.AcceptTcpClient();
    using var stream = client.GetStream();
    try {
        while (true) {
            byte[] header = new byte[4];
            stream.ReadExactly(header);
            int length = BinaryPrimitives.ReadInt32BigEndian(header);
            if (length < 8 || length > 16 * 1024 * 1024) break;
            byte[] request = new byte[length];
            stream.ReadExactly(request);
            var version = BinaryPrimitives.ReadInt16BigEndian(request.AsSpan(2, 2));
            byte[] body = version >= 0 && version <= 4 ? versions : [0,35,1,0,0,0,0,0];
            BinaryPrimitives.WriteInt32BigEndian(header, 4 + body.Length);
            stream.Write(header); stream.Write(request, 4, 4); stream.Write(body);
        }
    } catch (EndOfStreamException) { }
      catch (IOException error) { Console.Error.WriteLine(error.Message); }
}
