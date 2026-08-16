const std = @import("std");
const Io = std.Io;
const raytracer = @import("raytracer.zig");

pub fn main(init: std.process.Init) !void {
    const img_height = 1440;
    const img_width = 2560;

    // This is appropriate for anything that lives as long as the process.
    const arena: std.mem.Allocator = init.arena.allocator();

    // In order to do I/O operations need an `Io` instance.
    const io = init.io;

    const output_file = try std.Io.Dir.createFile(std.Io.Dir.cwd(), io, "test.ppm", .{});

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(output_file, io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    try stdout_writer.print("P3\n", .{});
    try stdout_writer.print("{d} {d}\n", .{ img_width, img_height });
    try stdout_writer.print("255\n", .{});

    var tracer = try raytracer.RayTracer.init(io, arena, img_height, img_width);

    try tracer.raytrace();

    try tracer.write(stdout_writer);

    try stdout_writer.flush();
}
