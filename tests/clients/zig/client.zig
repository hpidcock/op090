// Zig HTTPS client.
//
// std.http.Client uses Zig's own TLS implementation (no OpenSSL).
// std.crypto.Certificate.Bundle.rescan() on Linux reads SSL_CERT_FILE
// before falling back to /etc/ssl/certs and other system paths.
const std = @import("std");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var client = std.http.Client{ .allocator = allocator };
    defer client.deinit();

    // Load the CA bundle from the environment (SSL_CERT_FILE / SSL_CERT_DIR)
    // or from well-known system paths, whichever is found first.
    try client.ca_bundle.rescan(allocator);

    var response_body = std.ArrayList(u8).init(allocator);
    defer response_body.deinit();

    const result = try client.fetch(.{
        .location = .{ .url = "https://testserver:8443/" },
        .response_storage = .{ .dynamic = &response_body },
    });

    const stdout = std.io.getStdOut().writer();
    const stderr = std.io.getStdErr().writer();

    try stdout.print("status: {d}\n", .{@intFromEnum(result.status)});
    try stdout.print("body: {s}\n", .{response_body.items});

    if (result.status == .ok) {
        std.process.exit(0);
    } else {
        try stderr.print("error: unexpected status {d}\n", .{@intFromEnum(result.status)});
        std.process.exit(1);
    }
}
