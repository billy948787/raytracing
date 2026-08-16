const std = @import("std");

// Although this function looks imperative, it does not perform the build
// directly and instead it mutates the build graph (`b`) that will be then
// executed by an external runner. The functions in `std.Build` implement a DSL
// for defining build steps and express dependencies between them, allowing the
// build runner to parallelize the build automatically (and the cache system to
// know when a step doesn't need to be re-run).
pub fn build(b: *std.Build) !void {
    // iterate files in src/object to automatically generate Object dispatch union
    const object_dir = try std.Io.Dir.openDir(std.Io.Dir.cwd(), b.*.graph.io, "src/object", .{ .iterate = true });
    defer object_dir.close(b.*.graph.io);

    var object_dir_walker = try object_dir.walk(b.*.allocator);
    defer object_dir_walker.deinit();

    var object_files = try std.ArrayList([]const u8).initCapacity(b.allocator, 10);

    while (try object_dir_walker.next(b.*.graph.io)) |entry| {
        if (entry.kind != .file) continue;

        if (!std.mem.endsWith(u8, entry.basename, ".zig")) continue;
        if (std.mem.eql(u8, entry.basename, "object.zig")) continue;
        if (std.mem.eql(u8, entry.basename, "object_types.zig")) continue;
        if (std.mem.eql(u8, entry.basename, "hit_record.zig")) continue;
        try object_files.append(b.allocator, try b.allocator.dupe(u8, entry.basename));
    }

    const object_types_file = try std.Io.Dir.cwd().createFile(b.*.graph.io, "src/object/object_types.zig", .{});
    defer object_types_file.close(b.*.graph.io);
    var object_types_file_writer = object_types_file.writer(
        b.*.graph.io,
        &.{},
    );

    const object_types_writer = &object_types_file_writer.interface;

    try object_types_writer.print("pub const modules = [_]type{{\n", .{});

    for (object_files.items) |file_name| {
        try object_types_writer.print("    @import(\"{s}\"),\n", .{file_name});
    }

    try object_types_writer.print("}};", .{});

    try object_types_writer.flush();

    // Standard target options allow the person running `zig build` to choose
    // what target to build for. Here we do not override the defaults, which
    // means any target is allowed, and the default is native. Other options
    // for restricting supported target set are available.
    const target = b.standardTargetOptions(.{});
    // Standard optimization options allow the person running `zig build` to select
    // between Debug, ReleaseSafe, ReleaseFast, and ReleaseSmall. Here we do not
    // set a preferred release mode, allowing the user to decide how to optimize.
    const optimize = b.standardOptimizeOption(.{});

    const exe = b.addExecutable(.{
        .name = "raytracer",
        .root_module = b.createModule(.{
            // b.createModule defines a new module just like b.addModule but,
            // unlike b.addModule, it does not expose the module to consumers of
            // this package, which is why in this case we don't have to give it a name.
            .root_source_file = b.path("src/main.zig"),
            // Target and optimization levels must be explicitly wired in when
            // defining an executable or library (in the root module), and you
            // can also hardcode a specific target for an executable or library
            // definition if desireable (e.g. firmware for embedded devices).
            .target = target,
            .optimize = optimize,
        }),
    });

    // This declares intent for the executable to be installed into the
    // install prefix when running `zig build` (i.e. when executing the default
    // step). By default the install prefix is `zig-out/` but can be overridden
    // by passing `--prefix` or `-p`.
    b.installArtifact(exe);

    // This creates a top level step. Top level steps have a name and can be
    // invoked by name when running `zig build` (e.g. `zig build run`).
    // This will evaluate the `run` step rather than the default step.
    // For a top level step to actually do something, it must depend on other
    // steps (e.g. a Run step, as we will see in a moment).
    const run_step = b.step("run", "Run the app");

    // This creates a RunArtifact step in the build graph. A RunArtifact step
    // invokes an executable compiled by Zig. Steps will only be executed by the
    // runner if invoked directly by the user (in the case of top level steps)
    // or if another step depends on it, so it's up to you to define when and
    // how this Run step will be executed. In our case we want to run it when
    // the user runs `zig build run`, so we create a dependency link.
    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    // By making the run step depend on the default step, it will be run from the
    // installation directory rather than directly from within the cache directory.
    run_cmd.step.dependOn(b.getInstallStep());

    // This allows the user to pass arguments to the application in the build
    // command itself, like this: `zig build run -- arg1 arg2 etc`
    if (b.args) |args| {
        run_cmd.addArgs(args);
    }
}
