const Ray = @import("../ray.zig").Ray;
const HitRecord = @import("../hit_record.zig").HitRecord;
const ScatterResult = @import("scatter_result.zig").ScatterResult;
const vec3 = @import("../vec3.zig");
const std = @import("std");

pub const Type = struct {
    refraction_index: f64,
};

pub fn scatter(
    dielectric: Type,
    ray_in: Ray,
    hit_record: HitRecord,
) ?ScatterResult {
    const ray_in_unit = vec3.unit_vector(ray_in.direction);
    const eta_over_eta_prime = blk: {
        if (hit_record.is_front_face) {
            break :blk 1.0 / dielectric.refraction_index;
        }

        break :blk dielectric.refraction_index;
    };

    const next_direction = blk: {
        const cos_theta = @min(vec3.dot(-ray_in_unit, hit_record.normal), 1.0);
        const sin_theta = std.math.sqrt(1.0 - cos_theta * cos_theta);

        if (eta_over_eta_prime * sin_theta > 1.0) {
            break :blk vec3.reflect(ray_in_unit, hit_record.normal);
        }
        break :blk vec3.refract(ray_in_unit, hit_record.normal, eta_over_eta_prime);
    };
    const next_ray: Ray = .{ .direction = next_direction, .origin = hit_record.point };

    return ScatterResult{ .attenuation = .{ 1, 1, 1 }, .ray = next_ray };
}
