const vec3 = @import("../vec3.zig");
const Ray = @import("../ray.zig").Ray;

pub const ScatterResult = struct {
    attenuation: vec3.Vec3F,
    ray: Ray,
};
