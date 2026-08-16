const Point = @import("../point.zig").Point;
const Ray = @import("../ray.zig").Ray;
const HitRecord = @import("../hit_record.zig").HitRecord;
const vec3 = @import("../vec3.zig");
const std = @import("std");
const object_types = @import("object_types");

pub const Type = struct {
    center: Point,
    radius: f64,
};

pub fn hit(sphere: Type, ray_t_min: f64, ray_t_max: f64, ray: Ray) ?HitRecord {
    const oc = sphere.center.pos - ray.origin;
    const a = vec3.length_squared(ray.direction);
    const h = vec3.dot(ray.direction, oc);
    const c = vec3.length_squared(oc) - sphere.radius * sphere.radius;

    const discriminant = (h * h) - (a * c);

    if (discriminant < 0) {
        return null;
    }

    var t = (h - std.math.sqrt(discriminant)) / a;

    if (t <= ray_t_min or t >= ray_t_max) {
        t = (h + std.math.sqrt(discriminant)) / a;
    }

    if (t <= ray_t_min or t >= ray_t_max) {
        return null;
    }

    const hit_point = ray.at(t);

    const unit_normal_vector = vec3.unit_vector(hit_point.pos - sphere.center.pos);
    return HitRecord{
        .normal = unit_normal_vector,
        .point = hit_point,
        .t = t,
    };
}
