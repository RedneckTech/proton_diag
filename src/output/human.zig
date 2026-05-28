const std = @import("std");
const Io = std.Io;
const types = @import("../types.zig");

const SystemInfo = types.SystemInfo;

pub fn write(writer: *Io.Writer, info: SystemInfo) !void {
    try writer.writeAll("====================\n");
    try writer.writeAll("  proton-diag v0.1\n");
    try writer.writeAll("====================\n\n");

    try writer.writeAll("-- CPU --\n");
    try writer.print("  Model:          {s}\n", .{info.cpu.model_name});
    try writer.print("  Architecture:   {s}\n", .{info.cpu.architecture});
    try writer.print("  Physical cores: {}\n", .{info.cpu.physical_cores});
    try writer.print("  Logical cores:  {}\n", .{info.cpu.logical_cores});
    if (info.cpu.min_freq) |f| {
        try writer.print("  Min freq:       {} kHz\n", .{f});
    }
    if (info.cpu.max_freq) |f| {
        try writer.print("  Max freq:       {} kHz\n", .{f});
    }
    try writer.print("  Flags:          {d}\n", .{info.cpu.flags.len});
    try writer.writeAll("\n");

    try writer.writeAll("-- Memory --\n");
    try writer.print("  Total:     {} MB\n", .{info.memory.total_kb / 1024});
    try writer.print("  Available: {} MB\n", .{info.memory.available_kb / 1024});
    try writer.print("  Swap total: {} MB\n", .{info.memory.swap_total_kb / 1024});
    try writer.print("  Swap free:  {} MB\n", .{info.memory.swap_free_kb / 1024});
    try writer.writeAll("\n");

    try writer.writeAll("-- Kernel --\n");
    try writer.print("  Release:   {s}\n", .{info.kernel.release});
    try writer.print("  Version:   {s}\n", .{info.kernel.version});
    try writer.print("  Arch:      {s}\n", .{info.kernel.architecture});
    try writer.print("  Cmdline:   {s}\n", .{info.kernel.cmdline});
    try writer.writeAll("\n");

    try writer.writeAll("-- Distribution --\n");
    try writer.print("  Name:       {s}\n", .{info.distro.name});
    if (info.distro.pretty_name) |pn| {
        try writer.print("  Pretty name: {s}\n", .{pn});
    }
    if (info.distro.version) |v| {
        try writer.print("  Version:    {s}\n", .{v});
    }
    if (info.distro.id) |id| {
        try writer.print("  ID:         {s}\n", .{id});
    }
    try writer.writeAll("\n");

    try writer.writeAll("-- GPUs --\n");
    if (info.gpus.len == 0) {
        try writer.writeAll("  No GPUs detected\n");
    }
    for (info.gpus, 1..) |gpu, i| {
        try writer.print("  GPU {}:\n", .{i});
        try writer.print("    Vendor:    {s}\n", .{gpu.vendor});
        try writer.print("    Model ID:  {s}\n", .{gpu.model});
        try writer.print("    Driver:    {s}\n", .{gpu.driver});
        try writer.print("    PCI slot:  {s}\n", .{gpu.pci_slot});
        try writer.print("    DRM:       {s}\n", .{gpu.drm_device});
        if (gpu.vram_size) |vram| {
            try writer.print("    VRAM:      {} MB\n", .{vram / 1024 / 1024});
        }
        try writer.print("    Integrated: {}\n", .{gpu.is_integrated});
    }
    try writer.writeAll("\n");
}
