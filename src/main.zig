const std = @import("std");
const Io = std.Io;
const types = @import("types.zig");
const cpu_collector = @import("collectors/cpu.zig");
const memory_collector = @import("collectors/memory.zig");
const kernel_collector = @import("collectors/kernel.zig");
const distro_collector = @import("collectors/distro.zig");
const gpu_collector = @import("collectors/gpu.zig");
const json_output = @import("output/json.zig");
const human_output = @import("output/human.zig");

const SystemInfo = types.SystemInfo;

pub fn main(init: std.process.Init) !void {
    const arena = init.arena;
    const allocator = arena.allocator();
    const io = init.io;

    const args = try init.minimal.args.toSlice(allocator);

    var output_json = false;
    for (args) |arg| {
        if (std.mem.eql(u8, arg, "--json") or std.mem.eql(u8, arg, "-j")) {
            output_json = true;
        }
        if (std.mem.eql(u8, arg, "--help") or std.mem.eql(u8, arg, "-h")) {
            try printHelp(io);
            return;
        }
    }

    const info = try collectAll(allocator, io);

    var buf: [4096]u8 = undefined;
    var fw: Io.File.Writer = .init(.stdout(), io, &buf);
    const w = &fw.interface;

    if (output_json) {
        try json_output.write(w, info);
    } else {
        try human_output.write(w, info);
    }
    try w.flush();
}

fn printHelp(io: Io) !void {
    var buf: [1024]u8 = undefined;
    var fw: Io.File.Writer = .init(.stdout(), io, &buf);
    const w = &fw.interface;
    try w.writeAll(
        "proton-diag - Linux gaming diagnostic tool\n" ++
        "\n" ++
        "Usage: proton-diag [options]\n" ++
        "\n" ++
        "Options:\n" ++
        "  --json, -j    Output as JSON\n" ++
        "  --help, -h    Show this help\n",
    );
    try w.flush();
}

fn collectAll(allocator: std.mem.Allocator, io: Io) !SystemInfo {
    const cpu = try cpu_collector.collect(allocator, io);
    const memory = try memory_collector.collect(allocator, io);
    const kernel = try kernel_collector.collect(allocator, io);
    const distro = try distro_collector.collect(allocator, io);
    const gpus = try gpu_collector.collect(allocator, io);

    return SystemInfo{
        .cpu = cpu,
        .memory = memory,
        .kernel = kernel,
        .distro = distro,
        .gpus = gpus,
    };
}
