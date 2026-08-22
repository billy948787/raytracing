const Ray = @import("../ray.zig").Ray;
const HitRecord = @import("../hit_record.zig").HitRecord;
const ScatterResult = @import("scatter_result.zig").ScatterResult;
const vec3 = @import("../vec3.zig");

pub const Type = struct {
    albedo: vec3.Vec3F,
};

pub fn scatter(
    metal: Type,
    ray_in: Ray,
    hit_record: HitRecord,
) ?ScatterResult {
    const next_direction = vec3.reflect(ray_in.direction, hit_record.normal);
    const next_ray: Ray = .{ .direction = next_direction, .origin = hit_record.point };

    return ScatterResult{ .attenuation = metal.albedo, .ray = next_ray };
}
