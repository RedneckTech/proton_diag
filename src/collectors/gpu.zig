const std = @import("std");
const Io = std.Io;
const types = @import("../types.zig");

const GpuInfo = types.GpuInfo;

pub fn collect(allocator: std.mem.Allocator, io: Io) ![]GpuInfo {
    var gpus = std.ArrayList(GpuInfo).empty;

    const drm_dir = Io.Dir.openDirAbsolute(io, "/sys/class/drm", .{ .iterate = true }) catch {
        std.debug.print("Warning: /sys/class/drm not found\n", .{});
        return gpus.toOwnedSlice(allocator);
    };
    defer Io.Dir.close(drm_dir, io);

    var iter = Io.Dir.iterate(drm_dir);
    while (try iter.next(io)) |entry| {
        if (entry.kind != .directory and entry.kind != .sym_link) continue;
        if (!std.mem.startsWith(u8, entry.name, "card")) continue;
        if (std.mem.indexOfScalar(u8, entry.name, '-')) |_| continue;

        const device_sub = std.fmt.allocPrint(allocator, "{s}/device", .{entry.name}) catch continue;
        defer allocator.free(device_sub);
        const device_dir = Io.Dir.openDir(drm_dir, io, device_sub, .{}) catch continue;
        defer Io.Dir.close(device_dir, io);

        const vendor_code = readSysfsStr(device_dir, io, allocator, "vendor") orelse continue;
        const device_id = readSysfsStr(device_dir, io, allocator, "device") orelse continue;
        const driver_name = readDriverName(drm_dir, io, allocator, entry.name) orelse "unknown";

        try gpus.append(allocator, GpuInfo{
            .vendor = try allocator.dupe(u8, pciVendorName(vendor_code)),
            .model = device_id,
            .driver = try allocator.dupe(u8, driver_name),
            .pci_slot = try allocator.dupe(u8, entry.name),
            .drm_device = try allocator.dupe(u8, entry.name),
            .vram_size = null,
            .is_integrated = std.mem.eql(u8, vendor_code, "8086"),
        });
    }

    return gpus.toOwnedSlice(allocator);
}

fn pciVendorName(code: []const u8) []const u8 {
    if (std.mem.eql(u8, code, "1002")) return "AMD";
    if (std.mem.eql(u8, code, "10de")) return "NVIDIA";
    if (std.mem.eql(u8, code, "8086")) return "Intel";
    if (std.mem.eql(u8, code, "1a03")) return "ASPEED";
    if (std.mem.eql(u8, code, "1414")) return "Microsoft";
    if (std.mem.eql(u8, code, "1af4")) return "Red Hat";
    if (std.mem.eql(u8, code, "15ad")) return "VMware";
    return code;
}

fn readSysfsStr(dir: Io.Dir, io: Io, allocator: std.mem.Allocator, name: []const u8) ?[]const u8 {
    const file = Io.Dir.openFile(dir, io, name, .{}) catch return null;
    defer Io.File.close(file, io);
    var buf: [64]u8 = undefined;
    var reader = Io.File.reader(file, io, &buf);
    const content = reader.interface.allocRemaining(allocator, @enumFromInt(64)) catch return null;
    const trimmed = std.mem.trim(u8, content, " \n\r\t");
    if (std.mem.startsWith(u8, trimmed, "0x")) return trimmed[2..];
    return trimmed;
}

fn readDriverName(drm_dir: Io.Dir, io: Io, allocator: std.mem.Allocator, card_name: []const u8) ?[]const u8 {
    const link_path = std.fs.path.join(allocator, &.{ card_name, "device", "driver" }) catch return null;
    defer allocator.free(link_path);
    var link_buf: [256]u8 = undefined;
    const len = Io.Dir.readLink(drm_dir, io, link_path, &link_buf) catch return null;
    const target = link_buf[0..len];
    if (std.mem.lastIndexOfScalar(u8, target, '/')) |slash| {
        return allocator.dupe(u8, target[slash + 1 ..]) catch null;
    }
    return allocator.dupe(u8, target) catch null;
}
