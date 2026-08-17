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

    pub fn mul_vec3f(self: *Self, vec3f: vec3.Vec3F) *Self {
        inline for (0..3) |i| {
            self.data[i] = @intFromFloat(@as(f64, @floatFromInt(self.data[i])) * vec3f[i]);
        }
        return self;
    }
};
