const Point = @import("point.zig").Point;
const vec3 = @import("vec3.zig");

pub const HitRecord = struct {
    point: Point,
    normal: vec3.Vec3F,
    t: f64,
    is_front_face: bool,
};
