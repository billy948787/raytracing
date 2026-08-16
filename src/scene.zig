const std = @import("std");
const Object = @import("object/object.zig").Object;
const Ray = @import("ray.zig").Ray;
const HitRecord = @import("hit_record.zig").HitRecord;
const vec3 = @import("vec3.zig");

pub const Scene = struct {
    objects: std.ArrayList(Object),
    allocator: std.mem.Allocator,

    const Self = @This();

    pub fn init(allocator: std.mem.Allocator) !Scene {
        return Scene{
            .objects = try std.ArrayList(Object).initCapacity(allocator, 10),
            .allocator = allocator,
        };
    }

    pub fn add_object(self: *Self, object: Object) !void {
        try self.objects.append(self.allocator, object);
    }

    pub fn hit(self: *Self, ray: Ray) ?HitRecord {
        var closest_t: f64 = std.math.floatMax(f64);
        var result_hit_record: ?HitRecord = null;
        for (self.objects.items) |object| {
            if (object.hit(0.001, closest_t, ray)) |hit_record| {
                closest_t = @min(hit_record.t, closest_t);

                result_hit_record = hit_record;
            }
        }

        return result_hit_record;
    }
};
