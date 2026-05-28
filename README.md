# proton-diag

A Linux system diagnostic tool for driver and Proton development, written in Zig.

## Requirements

- Zig 0.16.0
- Linux (reads `/proc`, `/sys`)

## Build

```bash
zig build
```

## Usage

```bash
# Human-readable output (default)
zig build run

# JSON output
zig build run -- --json

# Build and run the binary directly
zig-out/bin/proton-diag --json
```

## Output

| Section  | Source                       |
|----------|------------------------------|
| CPU      | `/proc/cpuinfo`, sysfs       |
| Memory   | `/proc/meminfo`              |
| Kernel   | `uname()`, `/proc/cmdline`   |
| Distro   | `/etc/os-release`            |
| GPU      | `/sys/class/drm/card*/device`|

## Project Structure

```
src/
├── main.zig              # CLI entry point
├── types.zig             # Shared data structures
├── collectors/
│   ├── cpu.zig           # CPU info
│   ├── memory.zig        # Memory info + file reader helper
│   ├── kernel.zig        # Kernel/OS info
│   ├── distro.zig        # Distribution info
│   └── gpu.zig           # GPU info
└── output/
    ├── human.zig         # Human-readable output
    └── json.zig          # JSON output
```
