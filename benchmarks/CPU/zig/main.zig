const std = @import("std");

extern "c" fn write(
    fd: c_int,
    buffer: [*]const u8,
    count: usize,
) isize;

pub fn main() !void {
    const allocator = std.heap.page_allocator;

    const element_count: usize = 8_000_000;

    // Allocate memory.
    var timer = try std.time.Timer.start();

    const values = try allocator.alloc(u64, element_count);
    defer allocator.free(values);

    // Initialize the array.
    for (values, 0..) |*value, i| {
        value.* = @intCast(i);
    }

    // Transform every element.
    for (values) |*value| {
        value.* = value.* *% 3 +% 7;
    }

    // Calculate a checksum.
    var checksum: u64 = 0;

    for (values) |value| {
        checksum +%= value;
    }

    const elapsed_ns = timer.read();

    const duration_ms = elapsed_ns / 1_000_000;

    const elapsed_seconds =
        @as(f64, @floatFromInt(elapsed_ns)) / 1_000_000_000.0;

    const processed_elements = element_count * 3;

    const score =
        @as(f64, @floatFromInt(processed_elements)) / elapsed_seconds;

    // Generate JSON output.
    const output = try std.fmt.allocPrint(
        allocator,
        "{{\"benchmark\":\"Zig Memory Processing\",\"category\":\"Memory\",\"language\":\"Zig\",\"score\":{d},\"unit\":\"elements/sec\",\"duration_ms\":{d},\"checksum\":{d},\"success\":true}}\n",
        .{ score, duration_ms, checksum },
    );

    defer allocator.free(output);

    // Write JSON to stdout.
    _ = write(1, output.ptr, output.len);
}