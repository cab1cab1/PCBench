const std = @import("std");

const BLOCK_SIZE: usize = 4 * 1024 * 1024;
const TOTAL_SIZE: usize = 1024 * 1024 * 1024;
const FILE_NAME = "pcbench_nvme_throughput.tmp";

fn elapsedSeconds(start: i128) f64 {
    const now = std.time.nanoTimestamp();
    return @as(f64, @floatFromInt(now - start)) / 1_000_000_000.0;
}

pub fn main() !void {
    const allocator = std.heap.page_allocator;

    const buffer = try allocator.alloc(u8, BLOCK_SIZE);
    defer allocator.free(buffer);

    @memset(buffer, 0x5A);

    const file = try std.fs.cwd().createFile(FILE_NAME, .{
        .read = true,
        .truncate = true,
        .exclusive = true,
    });
    defer file.close();

    std.debug.print("PCBench NVMe Sequential Throughput\n", .{});
    std.debug.print("-----------------------------------\n", .{});

    // Sequential write test.
    const write_start = std.time.nanoTimestamp();

    var written: usize = 0;

    while (written < TOTAL_SIZE) {
        try file.writeAll(buffer);
        written += BLOCK_SIZE;
    }

    try file.sync();

    const write_time = elapsedSeconds(write_start);

    // Sequential read test.
    try file.seekTo(0);

    var checksum: u64 = 0;
    var read_total: usize = 0;

    const read_start = std.time.nanoTimestamp();

    while (read_total < TOTAL_SIZE) {
        const amount = try file.read(buffer);

        if (amount == 0) break;

        for (buffer[0..amount]) |byte| {
            checksum +%= byte;
        }

        read_total += amount;
    }

    const read_time = elapsedSeconds(read_start);

    const mib = @as(f64, @floatFromInt(TOTAL_SIZE)) /
        (1024.0 * 1024.0);

    const write_speed = if (write_time > 0)
        mib / write_time
    else
        0;

    const read_speed = if (read_time > 0)
        (@as(f64, @floatFromInt(read_total)) /
            (1024.0 * 1024.0)) / read_time
    else
        0;

    std.debug.print("Test size:    1024 MiB\n", .{});
    std.debug.print("Block size:   4 MiB\n", .{});
    std.debug.print("Write speed:  {d:.2} MiB/s\n", .{write_speed});
    std.debug.print("Read speed:   {d:.2} MiB/s\n", .{read_speed});
    std.debug.print("Checksum:     {d}\n", .{checksum});
}
