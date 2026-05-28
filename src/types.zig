const std = @import("std");

pub const CpuInfo = struct {
    model_name: []const u8,
    architecture: []const u8,
    physical_cores: u32,
    logical_cores: u32,
    flags: [][]const u8,
    min_freq: ?u64,
    max_freq: ?u64,
};

pub const MemoryInfo = struct {
    total_kb: u64,
    available_kb: u64,
    swap_total_kb: u64,
    swap_free_kb: u64,
};

pub const KernelInfo = struct {
    release: []const u8,
    version: []const u8,
    architecture: []const u8,
    cmdline: []const u8,
};

pub const DistroInfo = struct {
    name: []const u8,
    version: ?[]const u8 = null,
    id: ?[]const u8 = null,
    pretty_name: ?[]const u8 = null,
    variant: ?[]const u8 = null,
};

pub const GpuInfo = struct {
    vendor: []const u8,
    model: []const u8,
    driver: []const u8,
    pci_slot: []const u8,
    drm_device: []const u8,
    vram_size: ?u64 = null,
    is_integrated: bool = false,
};

pub const SystemInfo = struct {
    cpu: CpuInfo,
    memory: MemoryInfo,
    kernel: KernelInfo,
    distro: DistroInfo,
    gpus: []GpuInfo,
};
