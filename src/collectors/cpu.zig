const std = @import("std");
const Io = std.Io;
const types = @import("../types.zig");

const CpuInfo = types.CpuInfo;
const mem = @import("memory.zig");

pub fn collect(allocator: std.mem.Allocator, io: Io) !CpuInfo {
    const content = (try mem.readFileAlloc(allocator, io, "/proc/cpuinfo", 1024 * 64)) orelse
        return CpuInfo{
            .model_name = try allocator.dupe(u8, "unknown"),
            .architecture = @tagName(@import("builtin").cpu.arch),
            .physical_cores = 1,
            .logical_cores = 1,
            .flags = try allocator.dupe([]const u8, &[_][]const u8{}),
            .min_freq = null,
            .max_freq = null,
        };

    var model_name: []const u8 = "";
    var logical_cores: u32 = 0;
    var physical_cores: u32 = 0;
    var flags_list = std.ArrayList([]const u8).empty;

    var lines = std.mem.splitScalar(u8, content, '\n');
    while (lines.next()) |line| {
        if (std.mem.indexOfScalar(u8, line, ':')) |colon| {
            if (colon + 1 >= line.len) continue;
            const key = std.mem.trim(u8, line[0..colon], " \t");
            const value = std.mem.trim(u8, line[colon + 1 ..], " \t");

            if (std.mem.eql(u8, key, "model name") and model_name.len == 0) {
                model_name = try allocator.dupe(u8, value);
            } else if (std.mem.eql(u8, key, "processor")) {
                logical_cores += 1;
            } else if (std.mem.eql(u8, key, "flags") or std.mem.eql(u8, key, "Features")) {
                if (flags_list.items.len == 0) {
                    var it = std.mem.splitScalar(u8, value, ' ');
                    while (it.next()) |flag| {
                        if (flag.len > 0) {
                            try flags_list.append(allocator, try allocator.dupe(u8, flag));
                        }
                    }
                }
            } else if (std.mem.eql(u8, key, "cpu cores")) {
                physical_cores = std.fmt.parseInt(u32, value, 10) catch 0;
            }
        }
    }

    if (model_name.len == 0) model_name = try allocator.dupe(u8, "unknown");

    if (physical_cores == 0) {
        logical_cores = @max(logical_cores, 1);
        physical_cores = logical_cores;
    }

    const freq_dir = Io.Dir.openDirAbsolute(io, "/sys/devices/system/cpu", .{ .iterate = true }) catch {
        return CpuInfo{
            .model_name = model_name,
            .architecture = @tagName(@import("builtin").cpu.arch),
            .physical_cores = physical_cores,
            .logical_cores = logical_cores,
            .flags = try flags_list.toOwnedSlice(allocator),
            .min_freq = null,
            .max_freq = null,
        };
    };
    defer Io.Dir.close(freq_dir, io);

    var min_freq: ?u64 = null;
    var max_freq: ?u64 = null;

    for (0..256) |i| {
        const cpu_dir_name = std.fmt.allocPrint(allocator, "cpu{}", .{i}) catch break;
        defer allocator.free(cpu_dir_name);
        const cpu_dir = Io.Dir.openDir(freq_dir, io, cpu_dir_name, .{}) catch continue;
        defer Io.Dir.close(cpu_dir, io);

        if (readFreq(cpu_dir, io, "cpuinfo_min_freq")) |f| {
            if (min_freq == null or f < min_freq.?) min_freq = f;
        }
        if (readFreq(cpu_dir, io, "cpuinfo_max_freq")) |f| {
            if (max_freq == null or f > max_freq.?) max_freq = f;
        }
    }

    return CpuInfo{
        .model_name = model_name,
        .architecture = @tagName(@import("builtin").cpu.arch),
        .physical_cores = physical_cores,
        .logical_cores = logical_cores,
        .flags = try flags_list.toOwnedSlice(allocator),
        .min_freq = min_freq,
        .max_freq = max_freq,
    };
}

fn readFreq(dir: Io.Dir, io: Io, name: []const u8) ?u64 {
    const file = Io.Dir.openFile(dir, io, name, .{}) catch return null;
    defer Io.File.close(file, io);
    var buf: [32]u8 = undefined;
    var reader = Io.File.reader(file, io, &buf);
    const content = reader.interface.allocRemaining(std.heap.page_allocator, @enumFromInt(32)) catch return null;
    defer std.heap.page_allocator.free(content);
    const trimmed = std.mem.trim(u8, content, " \n\r\t");
    if (trimmed.len == 0) return null;
    return std.fmt.parseInt(u64, trimmed, 10) catch null;
}
