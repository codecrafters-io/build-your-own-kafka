const std = @import("std");
const net = std.Io.net;
const versions = [_]u8{0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0};

fn serve(allocator: std.mem.Allocator, io: std.Io, client: net.Stream) !void {
    var read_buffer: [4096]u8 = undefined;
    var reader = client.reader(io, &read_buffer);
    var writer = client.writer(io, &.{});
    while (true) {
        var header: [4]u8 = undefined;
        reader.interface.readSliceAll(&header) catch |err| switch (err) {
            error.EndOfStream => return,
            else => return err,
        };
        const length = std.mem.readInt(u32, &header, .big);
        if (length < 8 or length > 16 * 1024 * 1024) return error.InvalidFrame;
        const request = try allocator.alloc(u8, length);
        defer allocator.free(request);
        try reader.interface.readSliceAll(request);
        const version = std.mem.readInt(i16, request[2..4], .big);
        const unsupported = [_]u8{0,35,1,0,0,0,0,0};
        const body: []const u8 = if (version >= 0 and version <= 4) &versions else &unsupported;
        std.mem.writeInt(u32, &header, @intCast(4 + body.len), .big);
        try writer.interface.writeAll(&header);
        try writer.interface.writeAll(request[4..8]);
        try writer.interface.writeAll(body);
        try writer.interface.flush();
    }
}

pub fn main(init: std.process.Init) !void {
    const address = try net.IpAddress.parse("127.0.0.1", 9092);
    var server = try address.listen(init.io, .{ .reuse_address = true });
    defer server.deinit(init.io);
    while (true) {
        const client = try server.accept(init.io);
        defer client.close(init.io);
        serve(init.gpa, init.io, client) catch |err| std.debug.print("Client error: {}\n", .{err});
    }
}
