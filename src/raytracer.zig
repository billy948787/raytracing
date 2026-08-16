const std = @import("std");
const vec3 = @import("vec3.zig");
const Color = @import("color.zig").Color;
const Point = @import("point.zig").Point;
const Ray = @import("ray.zig").Ray;
const Sphere = @import("object/sphere.zig").Type;
const Object = @import("object/object.zig").Object;
const Scene = @import("scene.zig").Scene;

pub const RayTracer = struct {
    allocator: std.mem.Allocator,
    img_height: usize,
    img_width: usize,
    data_array_list: std.ArrayList(Color),
    viewport_height: f64,
    viewport_width: f64,
    viewport_u: vec3.Vec3F,
    viewport_v: vec3.Vec3F,
    viewport_pixel_delta_u: vec3.Vec3F,
    viewport_pixel_delta_v: vec3.Vec3F,
    viewport_top_left: Point,
    pixel00: Point,
    camera_center: Point,
    focal_length: f64,
    scene: Scene,

    const Self = @This();

    pub fn init(allocator: std.mem.Allocator, img_height: usize, img_width: usize) !RayTracer {
        const viewport_height: f64 = 2.0;
        const viewport_width = viewport_height * @as(f64, @floatFromInt(img_width)) / @as(f64, @floatFromInt(img_height));
        const camera_center: Point = .{ .pos = .{ 0, 0, 0 } };
        const focal_length: f64 = 1.0;

        const viewport_u: vec3.Vec3F = .{
            viewport_width, 0, 0,
        };

        const viewport_v: vec3.Vec3F = .{
            0,
            -viewport_height,
            0,
        };

        const viewport_pixel_delta_u: vec3.Vec3F = vec3.div_scalar(viewport_u, @as(f64, @floatFromInt(img_width)));
        const viewport_pixel_delta_v: vec3.Vec3F = vec3.div_scalar(viewport_v, @as(f64, @floatFromInt(img_height)));

        const viewport_top_left: Point = .{ .pos = camera_center.pos + vec3.Vec3F{ 0, 0, -focal_length } + vec3.div_scalar(-viewport_u, 2.0) + vec3.div_scalar(-viewport_v, 2.0) };

        const pixel00_location: Point = .{ .pos = viewport_top_left.pos + vec3.mul_scalar(viewport_pixel_delta_u + viewport_pixel_delta_v, 0.5) };

        var scene: Scene = try Scene.init(allocator);

        try scene.add_object(Object.init(Sphere{
            .center = .{
                .pos = .{ 0, 0, -1 },
            },
            .radius = 0.5,
        }));

        try scene.add_object(Object.init(Sphere{
            .center = .{
                .pos = .{ 0, -1001, -1 },
            },
            .radius = 1000,
        }));

        return RayTracer{
            .allocator = allocator,
            .img_height = img_height,
            .img_width = img_width,
            .data_array_list = try std.ArrayList(Color).initCapacity(allocator, img_height * img_width),
            .viewport_height = viewport_height,
            .viewport_width = viewport_width,
            .viewport_u = viewport_u,
            .viewport_v = viewport_v,
            .viewport_pixel_delta_u = viewport_pixel_delta_u,
            .viewport_pixel_delta_v = viewport_pixel_delta_v,
            .viewport_top_left = viewport_top_left,
            .pixel00 = pixel00_location,
            .camera_center = camera_center,
            .focal_length = focal_length,
            .scene = scene,
        };
    }

    pub fn raytrace(self: *Self) !void {
        for (0..self.img_height) |row| {
            for (0..self.img_width) |col| {
                const pixel_center: Point = .{ .pos = self.pixel00.pos + vec3.mul_scalar(self.viewport_pixel_delta_u, @as(f64, @floatFromInt(col))) + vec3.mul_scalar(self.viewport_pixel_delta_v, @as(f64, @floatFromInt(row))) };
                const ray: Ray = .{ .origin = self.camera_center.pos, .direction = pixel_center.pos - self.camera_center.pos };

                const pixel_color = self.get_ray_color(ray);
                self.data_array_list.insertAssumeCapacity(row * self.img_width + col, pixel_color);
            }
        }
    }

    pub fn write(self: *Self, writer: *std.Io.Writer) !void {
        for (0..self.img_height) |row| {
            for (0..self.img_width) |col| {
                try writer.print("{f}\n", .{vec3.fmt(self.data_array_list.items[row * self.img_width + col].data)});
            }
        }
    }

    fn get_ray_color(self: *const Self, ray: Ray) Color {
        const unit_direction = vec3.unit_vector(ray.direction);
        var result_color: ?Color = null;

        var closest_t: f64 = std.math.floatMax(f64);
        // std.debug.print("{d}", .{closest_t});

        for (self.scene.objects.items) |object| {
            if (object.hit(0, closest_t, ray)) |hit_record| {
                closest_t = @min(hit_record.t, closest_t);

                result_color = Color.from_vec3f(vec3.mul_scalar(vec3.plus_scalar(hit_record.normal, 1), 0.5));
            }
        }

        const a = (unit_direction[1] + 1.0) * 0.5;

        // std.debug.print("{d}", .{a});

        if (result_color == null) {
            result_color = Color.from_vec3f(vec3.mul_scalar(vec3.Vec3F{ 1.0, 1.0, 1.0 }, (1.0 - a)) + vec3.mul_scalar(vec3.Vec3F{ 0.5, 0.7, 1.0 }, (a)));
        }

        return result_color.?;
    }
};
