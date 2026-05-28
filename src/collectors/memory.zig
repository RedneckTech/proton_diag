const std = @import("std");
const Io = std.Io;
const types = @import("../types.zig");

const MemoryInfo = types.MemoryInfo;

pub fn collect(allocator: std.mem.Allocator, io: Io) !MemoryInfo {
    const content = try readFileAlloc(allocator, io, "/proc/meminfo", 1024 * 16) orelse
        return MemoryInfo{ .total_kb = 0, .available_kb = 0, .swap_total_kb = 0, .swap_free_kb = 0 };

    var total_kb: u64 = 0;
    var available_kb: u64 = 0;
    var swap_total_kb: u64 = 0;
    var swap_free_kb: u64 = 0;

    var lines = std.mem.splitScalar(u8, content, '\n');
    while (lines.next()) |line| {
        if (std.mem.indexOfScalar(u8, line, ':')) |colon| {
            if (colon + 1 >= line.len) continue;
            const key = std.mem.trim(u8, line[0..colon], " \t");
            const rest = std.mem.trim(u8, line[colon + 1 ..], " \t");
            const value_str = if (std.mem.indexOfAny(u8, rest, " \t")) |space| rest[0..space] else rest;
            const value = std.fmt.parseInt(u64, value_str, 10) catch continue;

            if (std.mem.eql(u8, key, "MemTotal")) {
                total_kb = value;
            } else if (std.mem.eql(u8, key, "MemAvailable")) {
                available_kb = value;
            } else if (std.mem.eql(u8, key, "SwapTotal")) {
                swap_total_kb = value;
            } else if (std.mem.eql(u8, key, "SwapFree")) {
                swap_free_kb = value;
            }
        }
    }

    return MemoryInfo{
        .total_kb = total_kb,
        .available_kb = available_kb,
        .swap_total_kb = swap_total_kb,
        .swap_free_kb = swap_free_kb,
    };
}

pub fn readFileAlloc(allocator: std.mem.Allocator, io: Io, path: []const u8, max_size: usize) !?[]u8 {
    const file = Io.Dir.openFileAbsolute(io, path, .{}) catch return null;
    defer Io.File.close(file, io);

    const buf = try allocator.alloc(u8, max_size);
    const n = try Io.File.readPositionalAll(file, io, buf, 0);
    if (n == 0) {
        allocator.free(buf);
        return &[_]u8{};
    }
    return @as(?[]u8, try allocator.realloc(buf, n));
}
