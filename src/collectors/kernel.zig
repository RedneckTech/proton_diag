const std = @import("std");
const Io = std.Io;
const types = @import("../types.zig");

const KernelInfo = types.KernelInfo;
const mem = @import("memory.zig");

pub fn collect(allocator: std.mem.Allocator, io: Io) !KernelInfo {
    const uname = std.posix.uname();

    const release = try allocator.dupe(u8, std.mem.sliceTo(&uname.release, 0));
    const version = try allocator.dupe(u8, std.mem.sliceTo(&uname.version, 0));
    const machine = try allocator.dupe(u8, std.mem.sliceTo(&uname.machine, 0));

    const cmdline_raw = (try mem.readFileAlloc(allocator, io, "/proc/cmdline", 4096)) orelse try allocator.dupe(u8, "");

    return KernelInfo{
        .release = release,
        .version = version,
        .architecture = machine,
        .cmdline = std.mem.trim(u8, cmdline_raw, " \n\r\t"),
    };
}
