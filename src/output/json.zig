const std = @import("std");
const Io = std.Io;
const types = @import("../types.zig");

const SystemInfo = types.SystemInfo;

pub fn write(writer: *Io.Writer, info: SystemInfo) !void {
    try writer.writeAll("{\n");

    try writer.writeAll("  \"cpu\": {\n");
    try writeJsonString(writer, "model_name"); try writer.writeAll(": "); try writeJsonString(writer, info.cpu.model_name); try writer.writeAll(",\n");
    try writeJsonString(writer, "architecture"); try writer.writeAll(": "); try writeJsonString(writer, info.cpu.architecture); try writer.writeAll(",\n");
    try writer.print("  \"physical_cores\": {},\n", .{info.cpu.physical_cores});
    try writer.print("  \"logical_cores\": {},\n", .{info.cpu.logical_cores});
    try writer.writeAll("    \"flags\": [\n");
    for (info.cpu.flags, 0..) |flag, i| {
        try writer.writeAll("      ");
        try writeJsonString(writer, flag);
        if (i < info.cpu.flags.len - 1) try writer.writeAll(",");
        try writer.writeAll("\n");
    }
    try writer.writeAll("    ],\n");
    try writeJsonField(writer, "min_freq_khz", info.cpu.min_freq); try writer.writeAll(",\n");
    try writeJsonField(writer, "max_freq_khz", info.cpu.max_freq); try writer.writeAll("\n");
    try writer.writeAll("  },\n");

    try writer.writeAll("  \"memory\": {\n");
    try writer.print("    \"total_kb\": {},\n", .{info.memory.total_kb});
    try writer.print("    \"available_kb\": {},\n", .{info.memory.available_kb});
    try writer.print("    \"swap_total_kb\": {},\n", .{info.memory.swap_total_kb});
    try writer.print("    \"swap_free_kb\": {}\n", .{info.memory.swap_free_kb});
    try writer.writeAll("  },\n");

    try writer.writeAll("  \"kernel\": {\n");
    try writeJsonString(writer, "release"); try writer.writeAll(": "); try writeJsonString(writer, info.kernel.release); try writer.writeAll(",\n");
    try writeJsonString(writer, "version"); try writer.writeAll(": "); try writeJsonString(writer, info.kernel.version); try writer.writeAll(",\n");
    try writeJsonString(writer, "architecture"); try writer.writeAll(": "); try writeJsonString(writer, info.kernel.architecture); try writer.writeAll(",\n");
    try writeJsonString(writer, "cmdline"); try writer.writeAll(": "); try writeJsonString(writer, info.kernel.cmdline); try writer.writeAll("\n");
    try writer.writeAll("  },\n");

    try writer.writeAll("  \"distro\": {\n");
    try writeJsonString(writer, "name"); try writer.writeAll(": "); try writeJsonString(writer, info.distro.name); try writer.writeAll(",\n");
    try writer.writeAll("  \"version\": "); try writeJsonOptionalString(writer, info.distro.version); try writer.writeAll(",\n");
    try writer.writeAll("  \"id\": "); try writeJsonOptionalString(writer, info.distro.id); try writer.writeAll(",\n");
    try writer.writeAll("  \"pretty_name\": "); try writeJsonOptionalString(writer, info.distro.pretty_name); try writer.writeAll("\n");
    try writer.writeAll("  },\n");

    try writer.writeAll("  \"gpus\": [\n");
    for (info.gpus, 0..) |gpu, i| {
        try writer.writeAll("    {\n");
        try writeJsonString(writer, "vendor"); try writer.writeAll(": "); try writeJsonString(writer, gpu.vendor); try writer.writeAll(",\n");
        try writeJsonString(writer, "model"); try writer.writeAll(": "); try writeJsonString(writer, gpu.model); try writer.writeAll(",\n");
        try writeJsonString(writer, "driver"); try writer.writeAll(": "); try writeJsonString(writer, gpu.driver); try writer.writeAll(",\n");
        try writeJsonString(writer, "pci_slot"); try writer.writeAll(": "); try writeJsonString(writer, gpu.pci_slot); try writer.writeAll(",\n");
        try writeJsonString(writer, "drm_device"); try writer.writeAll(": "); try writeJsonString(writer, gpu.drm_device); try writer.writeAll(",\n");
        try writeJsonField(writer, "vram_size", gpu.vram_size); try writer.writeAll(",\n");
        try writer.print("      \"is_integrated\": {}\n", .{gpu.is_integrated});
        try writer.writeAll("    }");
        if (i < info.gpus.len - 1) try writer.writeAll(",");
        try writer.writeAll("\n");
    }
    try writer.writeAll("  ]\n");

    try writer.writeAll("}\n");
}

fn writeJsonString(writer: *Io.Writer, s: []const u8) !void {
    try writer.writeByte('"');
    for (s) |c| {
        switch (c) {
            '"' => try writer.writeAll("\\\""),
            '\\' => try writer.writeAll("\\\\"),
            '\n' => try writer.writeAll("\\n"),
            '\r' => try writer.writeAll("\\r"),
            '\t' => try writer.writeAll("\\t"),
            else => try writer.writeByte(c),
        }
    }
    try writer.writeByte('"');
}

fn writeJsonOptionalString(writer: *Io.Writer, opt: ?[]const u8) !void {
    if (opt) |s| {
        try writeJsonString(writer, s);
    } else {
        try writer.writeAll("null");
    }
}

fn writeJsonField(writer: *Io.Writer, name: []const u8, value: ?u64) !void {
    try writer.writeAll("    \"");
    try writer.writeAll(name);
    try writer.writeAll("\": ");
    if (value) |v| {
        try writer.print("{}", .{v});
    } else {
        try writer.writeAll("null");
    }
}
