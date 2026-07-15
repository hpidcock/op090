// Zig 0.16.0 HTTPS client.
//
// std.http.Client uses Zig's own TLS implementation (no OpenSSL).
// In 0.16.0 the client uses the "I/O as an Interface" design: it requires
// a std.Io instance for all network operations.  CA bundle loading is done
// internally by the client; whether it respects SSL_CERT_FILE is what this
// test measures.
const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;

    var http_client: std.http.Client = .{ .allocator = gpa, .io = io };
    defer http_client.deinit();

    var request = try http_client.request(.GET, .{
        .scheme = "https",
        .host = .{ .percent_encoded = "testserver" },
        .port = 8443,
        .path = .{ .percent_encoded = "/" },
    }, .{});
    defer request.deinit();

    try request.sendBodiless();

    var header_buf: [8192]u8 = undefined;
    const response = try request.receiveHead(&header_buf);

    std.log.info("status: {d} {s}", .{ response.head.status, response.head.reason });

    if (response.head.status != .ok) {
        std.log.err("unexpected status: {d}", .{response.head.status});
        std.process.exit(1);
    }
}
