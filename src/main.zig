const std = @import("std");
const Io = std.Io;
const raytracer = @import("core/raytracer.zig");

pub fn main(init: std.process.Init) !void {
    const img_height = 200;
    const img_width = 100;

    // This is appropriate for anything that lives as long as the process.
    const arena: std.mem.Allocator = init.arena.allocator();

    // In order to do I/O operations need an `Io` instance.
    const io = init.io;

    const output_file = try std.Io.Dir.createFile(std.Io.Dir.cwd(), io, "test.ppm", .{});

    // Stdout is for the actual output of your application, for example if you
    // are implementing gzip, then only the compressed bytes should be sent to
    // stdout, not any debugging messages.
    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(output_file, io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    try stdout_writer.print("P3\n", .{});
    try stdout_writer.print("{d} {d}\n", .{ img_width, img_height });
    try stdout_writer.print("255\n", .{});

    var tracer = try raytracer.RayTracer.init(arena, img_height, img_width);

    try tracer.raytrace();

    try tracer.write(stdout_writer);

    try stdout_writer.flush();
}
