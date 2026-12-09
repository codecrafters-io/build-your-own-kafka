import net from "node:net";

const versions = Buffer.from([0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0]);
net.createServer((client) => {
  let buffered = Buffer.alloc(0);
  client.on("error", (error) => console.error(error.message));
  client.on("data", (chunk) => {
    buffered = Buffer.concat([buffered, chunk]);
    while (buffered.length >= 4) {
      const size = buffered.readUInt32BE(0);
      if (size < 8 || size > 16 * 1024 * 1024) { client.destroy(); return; }
      if (buffered.length < size + 4) return;
      const request = buffered.subarray(4, size + 4);
      const version = request.readInt16BE(2);
      const body = version >= 0 && version <= 4 ? versions : Buffer.from([0,35,1,0,0,0,0,0]);
      const header = Buffer.alloc(8);
      header.writeUInt32BE(4 + body.length, 0);
      request.copy(header, 4, 4, 8);
      client.write(Buffer.concat([header, body]));
      buffered = buffered.subarray(size + 4);
    }
  });
}).listen(9092, "127.0.0.1");
