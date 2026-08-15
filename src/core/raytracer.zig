const std = @import("std");
const vec3 = @import("vec3.zig");

pub const RayTracer = struct {
    allocator: std.mem.Allocator,
    img_height: usize,
    img_width: usize,
    data_array_list: std.ArrayList(vec3.Vec3U),

    const Self = @This();

    pub fn init(allocator: std.mem.Allocator, img_height: usize, img_width: usize) !RayTracer {
        return RayTracer{
            .allocator = allocator,
            .img_height = img_height,
            .img_width = img_width,
            .data_array_list = try std.ArrayList(vec3.Vec3U).initCapacity(allocator, img_height * img_width),
        };
    }

    pub fn raytrace(self: *Self) !void {
        for (0..self.img_height) |row| {
            for (0..self.img_width) |col| {
                const rgb: vec3.Vec3F = .{
                    @as(f32, @floatFromInt(row)) / @as(f32, @floatFromInt(self.img_height)),
                    @as(f32, @floatFromInt(col)) / @as(f32, @floatFromInt(self.img_width)),
                    0,
                };

                self.data_array_list.insertAssumeCapacity(row * self.img_width + col, to_color(rgb));
            }
        }
    }

    pub fn write(self: *Self, writer: *std.Io.Writer) !void {
        for (0..self.img_height) |row| {
            for (0..self.img_width) |col| {
                try writer.print("{f}\n", .{vec3.fmt(self.data_array_list.items[row * self.img_width + col])});
            }
        }
    }
};

fn to_color(u: vec3.Vec3F) vec3.Vec3U {
    return .{
        @intFromFloat(@as(f32, 255.0) * u[0]),
        @intFromFloat(@as(f32, 255.0) * u[1]),
        @intFromFloat(@as(f32, 255.0) * u[2]),
    };
}
