const std = @import("std");
const vec3 = @import("vec3.zig");
const utils = @import("utils.zig");
const Color = @import("color.zig").Color;
const Point = @import("point.zig").Point;
const Ray = @import("ray.zig").Ray;
const Sphere = @import("object/sphere.zig").Type;
const Object = @import("object/object.zig").Object;
const Scene = @import("scene.zig").Scene;
const Metal = @import("material/metal.zig").Type;
const Diffuse = @import("material/diffuse.zig").Type;
const Dielectric = @import("material/dielectric.zig").Type;
const Material = @import("material/material.zig").Material;
const RAY_DEPTH_SIZE: usize = 10;
const RAY_PER_PIXEL: usize = 100;

pub const RayTracer = struct {
    io: std.Io,
    thread_group: std.Io.Group,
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

    pub fn init(io: std.Io, allocator: std.mem.Allocator, img_height: usize, img_width: usize) !RayTracer {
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
            .material = Material.init(
                Diffuse{ .albedo = .{ 0.1, 0.1, 1 } },
            ),
        }));

        try scene.add_object(Object.init(Sphere{
            .center = .{
                .pos = .{ 1, 0, -1 },
            },
            .radius = 0.5,
            .material = Material.init(
                Dielectric{ .refraction_index = 1.0 / 1.33 },
            ),
        }));

        try scene.add_object(Object.init(Sphere{
            .center = .{
                .pos = .{ -1, 0, -1 },
            },
            .radius = 0.5,
            .material = Material.init(
                Metal{ .albedo = .{ 0.8, 0.8, 0.8 } },
            ),
        }));

        try scene.add_object(Object.init(Sphere{
            .center = .{
                .pos = .{ 0, -100.5, -1 },
            },
            .radius = 100,
            .material = Material.init(
                Diffuse{ .albedo = .{ 0.1, 1, 0.1 } },
            ),
        }));

        var data_array_list = try std.ArrayList(Color).initCapacity(allocator, img_height * img_width);
        try data_array_list.resize(allocator, img_height * img_width);

        return RayTracer{
            .allocator = allocator,
            .img_height = img_height,
            .img_width = img_width,
            .data_array_list = data_array_list,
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
            .thread_group = std.Io.Group.init,
            .io = io,
        };
    }

    pub fn deinit(self: *Self) void {
        self.thread_group.cancel(self.io);
    }

    pub fn raytrace(self: *Self) !void {
        // const cpu_core_num = try std.Thread.getCpuCount();

        const chunk_size: usize = 2;
        var row: usize = 0;

        // for (0..self.img_height) |row| {
        //     self.thread_group.async(self.io, get_pixel_color, .{ self, row });
        // }

        while (row + chunk_size < self.img_height) {
            self.thread_group.async(self.io, get_pixel_color, .{ self, row, row + chunk_size });
            row += chunk_size;
        }

        const rest = self.img_height - row;

        if (rest > 0) {
            self.thread_group.async(self.io, get_pixel_color, .{ self, row, row + rest });
        }
        try self.thread_group.await(self.io);
    }

    pub fn write(self: *Self, writer: *std.Io.Writer) !void {
        for (0..self.img_height) |row| {
            for (0..self.img_width) |col| {
                try writer.print("{f}\n", .{vec3.fmt(self.data_array_list.items[row * self.img_width + col].data)});
            }
        }
    }

    fn get_pixel_color(self: *Self, start_row: usize, end_row: usize) void {
        for (start_row..end_row) |i| {
            for (0..self.img_width) |j| {
                var total_color: vec3.Vec3U = .{ 0, 0, 0 };
                for (0..RAY_PER_PIXEL) |_| {
                    const offset_x = utils.random_interval(f64, -0.5, 0.5);
                    const offset_y = utils.random_interval(f64, -0.5, 0.5);
                    const pixel_center: Point = .{ .pos = self.pixel00.pos + vec3.mul_scalar(self.viewport_pixel_delta_u, offset_x + @as(f64, @floatFromInt(j))) + vec3.mul_scalar(self.viewport_pixel_delta_v, offset_y + @as(f64, @floatFromInt(i))) };
                    const ray: Ray = .{ .origin = self.camera_center, .direction = pixel_center.pos - self.camera_center.pos };

                    const pixel_color = self.get_ray_color(ray, RAY_DEPTH_SIZE);
                    // self.data_array_list.items[i * self.img_width + j] = pixel_color;
                    total_color += pixel_color.data;
                }
                total_color = vec3.div_scalar(total_color, 100);

                self.data_array_list.items[i * self.img_width + j] = Color{ .data = total_color };
            }
        }
    }

    fn get_ray_color(self: *Self, ray: Ray, stack_depth: usize) Color {
        if (stack_depth == 0) return Color{ .data = .{ 0, 0, 0 } };

        const unit_direction = vec3.unit_vector(ray.direction);

        const a = (unit_direction[1] + 1.0) * 0.5;

        // std.debug.print("{d}", .{a});
        if (self.scene.hit(ray)) |hit_record| {
            if (hit_record.material.scatter(ray, hit_record)) |scatter_result| {
                return Color.mul_vec3f(self.get_ray_color(scatter_result.ray, stack_depth - 1), scatter_result.attenuation);
            }

            return Color{ .data = .{ 0, 0, 0 } };
        }

        return Color.from_vec3f(vec3.mul_scalar(vec3.Vec3F{ 1.0, 1.0, 1.0 }, (1.0 - a)) + vec3.mul_scalar(vec3.Vec3F{ 0.5, 0.7, 1.0 }, (a)));
    }
};
