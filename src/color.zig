const vec3 = @import("vec3.zig");

pub const Color = struct {
    data: vec3.Vec3U,

    const Self = @This();

    pub fn from_vec3f(u: vec3.Vec3F) Self {
        return .{ .data = .{
            @intFromFloat(@as(f64, 255.0) * u[0]),
            @intFromFloat(@as(f64, 255.0) * u[1]),
            @intFromFloat(@as(f64, 255.0) * u[2]),
        } };
    }

    pub fn mul_vec3f(color: Color, vec3f: vec3.Vec3F) Color {
        var result_color: Color = color;

        inline for (0..3) |i| {
            result_color.data[i] = @intFromFloat(@as(f64, @floatFromInt(result_color.data[i])) * vec3f[i]);
        }
        return result_color;
    }
};
