const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{
        .default_target = .{
            .cpu_arch = .x86,
            .os_tag = .windows,
            .abi = .gnu,
        },
    });
    const optimize = b.standardOptimizeOption(.{});

    const dll = b.addLibrary(.{
        .name = "fix_noita_unsafely",
        .linkage = .dynamic,
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/dll.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });

    dll.root_module.addCMacro("_ALLOCA_S_MARKER_SIZE", "0"); // hax to fix compiler bug
    dll.root_module.addIncludePath(b.path("src/vendor/SDL2"));

    b.installArtifact(dll);
}
