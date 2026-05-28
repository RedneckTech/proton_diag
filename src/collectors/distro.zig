const std = @import("std");
const Io = std.Io;
const types = @import("../types.zig");

const DistroInfo = types.DistroInfo;
const mem = @import("memory.zig");

pub fn collect(allocator: std.mem.Allocator, io: Io) !DistroInfo {
    const paths = [_][]const u8{ "/etc/os-release", "/usr/lib/os-release" };

    for (paths) |path| {
        if (try parseOsRelease(allocator, io, path)) |info| return info;
    }

    return DistroInfo{ .name = try allocator.dupe(u8, "Linux") };
}

fn parseOsRelease(allocator: std.mem.Allocator, io: Io, path: []const u8) !?DistroInfo {
    const content = (mem.readFileAlloc(allocator, io, path, 1024 * 8) catch null) orelse return null;
    defer allocator.free(content);

    var name: ?[]const u8 = null;
    var version: ?[]const u8 = null;
    var id: ?[]const u8 = null;
    var pretty_name: ?[]const u8 = null;

    var lines = std.mem.splitScalar(u8, content, '\n');
    while (lines.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \t\r");
        if (trimmed.len == 0 or trimmed[0] == '#') continue;
        if (std.mem.indexOfScalar(u8, trimmed, '=')) |eq| {
            const key = std.mem.trim(u8, trimmed[0..eq], " \t");
            const raw_value = std.mem.trim(u8, trimmed[eq + 1 ..], " \t");
            const value = stripQuotes(raw_value);

            if (std.mem.eql(u8, key, "NAME")) {
                name = try allocator.dupe(u8, value);
            } else if (std.mem.eql(u8, key, "VERSION_ID")) {
                version = try allocator.dupe(u8, value);
            } else if (std.mem.eql(u8, key, "ID")) {
                id = try allocator.dupe(u8, value);
            } else if (std.mem.eql(u8, key, "PRETTY_NAME")) {
                pretty_name = try allocator.dupe(u8, value);
            }
        }
    }

    return DistroInfo{
        .name = name orelse try allocator.dupe(u8, "Linux"),
        .version = version,
        .id = id,
        .pretty_name = pretty_name,
    };
}

fn stripQuotes(s: []const u8) []const u8 {
    if (s.len >= 2 and s[0] == '"' and s[s.len - 1] == '"') return s[1 .. s.len - 1];
    return s;
}
