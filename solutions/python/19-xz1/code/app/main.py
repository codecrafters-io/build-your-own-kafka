import socket
import struct

API_VERSIONS = bytes([0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0])

def read_exact(client, length):
    data = bytearray()
    while len(data) < length:
        chunk = client.recv(length - len(data))
        if not chunk:
            return None
        data.extend(chunk)
    return bytes(data)

with socket.socket() as server:
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind(("127.0.0.1", 9092))
    server.listen()
    while True:
        client, _ = server.accept()
        with client:
            while (header := read_exact(client, 4)) is not None:
                length = struct.unpack(">I", header)[0]
                if not 8 <= length <= 16 * 1024 * 1024:
                    break
                request = read_exact(client, length)
                if request is None:
                    break
                version = struct.unpack(">h", request[2:4])[0]
                body = API_VERSIONS if 0 <= version <= 4 else bytes([0, 35, 1, 0, 0, 0, 0, 0])
                response = request[4:8] + body
                client.sendall(struct.pack(">I", len(response)) + response)
