const vec3 = @import("vec3.zig");
const Point = @import("point.zig").Point;

pub const Ray = struct {
    origin: vec3.Vec3F,
    direction: vec3.Vec3F,

    const Self = @This();

    pub fn at(self: *const Self, t: f64) Point {
        return vec3.plus_scalar(self.origin, t);
    }
};
