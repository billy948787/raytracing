const Ray = @import("../ray.zig").Ray;
const HitRecord = @import("../hit_record.zig").HitRecord;
const ScatterResult = @import("scatter_result.zig").ScatterResult;
const vec3 = @import("../vec3.zig");

pub const Type = struct {
    albedo: vec3.Vec3F,
};

pub fn scatter(
    diffuse: Type,
    ray_in: Ray,
    hit_record: HitRecord,
) ?ScatterResult {
    const next_direction = ray_in.direction - vec3.mul_scalar(hit_record.normal, 2 * vec3.dot(ray_in.direction, hit_record.normal));

    const next_ray: Ray = .{ .direction = next_direction, .origin = hit_record.point };

    return ScatterResult{ .attenuation = diffuse.albedo, .ray = next_ray };
}
