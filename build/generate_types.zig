const std = @import("std");

pub const Options = struct {
    source_dir: []const u8,
    output_file: []const u8,
    exclude: []const []const u8 = &.{},
};

pub fn generate(b: *std.Build, options: Options) !void {
    const cwd = std.Io.Dir.cwd();
    const io = b.graph.io;
    const allocator = b.allocator;

    var dir = try cwd.openDir(
        io,
        options.source_dir,
        .{ .iterate = true },
    );
    defer dir.close(io);

    var walker = try dir.walk(allocator);
    defer walker.deinit();

    var files = try std.ArrayList([]const u8).initCapacity(
        allocator,
        10,
    );

    defer {
        for (files.items) |file_name| {
            allocator.free(file_name);
        }

        files.deinit(allocator);
    }

    while (try walker.next(io)) |entry| {
        if (entry.kind != .file)
            continue;

        if (!std.mem.endsWith(u8, entry.basename, ".zig"))
            continue;

        if (isExcluded(entry.basename, options.exclude))
            continue;

        try files.append(
            allocator,
            try allocator.dupe(u8, entry.basename),
        );
    }

    std.mem.sortUnstable(
        []const u8,
        files.items,
        {},
        lessThan,
    );

    const output = try cwd.createFile(
        io,
        options.output_file,
        .{},
    );
    defer output.close(io);

    var file_writer = output.writer(
        io,
        &.{},
    );

    const writer = &file_writer.interface;

    try writer.writeAll(
        "pub const modules = [_]type{\n",
    );

    for (files.items) |file_name| {
        try writer.print(
            "    @import(\"{s}\"),\n",
            .{file_name},
        );
    }

    try writer.writeAll("};\n");

    try writer.flush();
}

fn isExcluded(
    file_name: []const u8,
    exclude: []const []const u8,
) bool {
    for (exclude) |excluded| {
        if (std.mem.eql(u8, file_name, excluded))
            return true;
    }

    return false;
}

fn lessThan(
    _: void,
    lhs: []const u8,
    rhs: []const u8,
) bool {
    return std.mem.lessThan(u8, lhs, rhs);
}
