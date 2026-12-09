import java.io.*;
import java.net.*;

public class Main {
    static final byte[] VERSIONS = new byte[]{0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0};

    public static void main(String[] args) throws IOException {
        try (var server = new ServerSocket()) {
            server.setReuseAddress(true);
            server.bind(new InetSocketAddress("127.0.0.1", 9092));
            while (true) {
                try (var client = server.accept()) {
                    var input = new DataInputStream(client.getInputStream());
                    var output = new DataOutputStream(client.getOutputStream());
                    while (true) {
                        int length;
                        try { length = input.readInt(); } catch (EOFException e) { break; }
                        if (length < 8 || length > 16 * 1024 * 1024) break;
                        byte[] request = input.readNBytes(length);
                        if (request.length != length) break;
                        int version = (short) (((request[2] & 255) << 8) | (request[3] & 255));
                        byte[] body = version >= 0 && version <= 4 ? VERSIONS : new byte[]{0,35,1,0,0,0,0,0};
                        output.writeInt(4 + body.length);
                        output.write(request, 4, 4);
                        output.write(body);
                        output.flush();
                    }
                } catch (IOException e) { System.err.println(e.getMessage()); }
            }
        }
    }
}
