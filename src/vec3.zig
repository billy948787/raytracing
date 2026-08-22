const std = @import("std");

pub const Vec3I = @Vector(3, i32);
pub const Vec3U = @Vector(3, u32);
pub const Vec3F = @Vector(3, f64);

var prng: std.Random.DefaultPrng = .init(42);

fn format(Vec: type) @Fn(&[_]type{ Vec, *std.Io.Writer }, &[_]std.builtin.Type.Fn.Param.Attributes{ .{}, .{} }, std.Io.Writer.Error!void, .{}) {
    const inner_struct = struct {
        fn inner(vec: Vec, writer: *std.Io.Writer) std.Io.Writer.Error!void {
            try writer.print("{d} {d} {d}", .{ vec[0], vec[1], vec[2] });
        }
    };
    return inner_struct.inner;
}

pub fn fmt(vec: anytype) std.fmt.Alt(@TypeOf(vec), format(@TypeOf(vec))) {
    return .{ .data = vec };
}

pub fn dot(u: anytype, v: anytype) @TypeOf(u[0]) {
    return u[0] * v[0] + u[1] * v[1] + u[2] * v[2];
}

pub fn unit_vector(u: anytype) @TypeOf(u) {
    return u / @as(@TypeOf(u), @splat(length(u)));
}

pub fn length(u: anytype) @TypeOf(u[0]) {
    return std.math.sqrt(length_squared(u));
}

pub fn length_squared(u: anytype) @TypeOf(u[0]) {
    return dot(u, u);
}

pub fn cross(u: anytype, v: anytype) @TypeOf(u) {
    return .{
        u[1] * v[2] - u[2] * v[1],
        u[2] * v[0] - u[0] * v[2],
        u[0] * v[1] - u[1] * v[0],
    };
}

pub fn plus_scalar(u: anytype, scalar: anytype) @TypeOf(u) {
    switch (@typeInfo(@TypeOf(scalar))) {
        .int, .float, .comptime_int, .comptime_float => {},
        else => @compileError("scalar must be int or float"),
    }
    return u + @as(@TypeOf(u), @splat(scalar));
}

pub fn minus_scalar(u: anytype, scalar: anytype) @TypeOf(u) {
    switch (@typeInfo(@TypeOf(scalar))) {
        .int, .float, .comptime_int, .comptime_float => {},
        else => @compileError("scalar must be int or float"),
    }
    return u - @as(@TypeOf(u), @splat(scalar));
}
pub fn mul_scalar(u: anytype, scalar: anytype) @TypeOf(u) {
    switch (@typeInfo(@TypeOf(scalar))) {
        .int, .float, .comptime_int, .comptime_float => {},
        else => @compileError("scalar must be int or float"),
    }
    if (@typeInfo(@TypeOf(u[0])) != .float) {
        var result_u = u;
        inline for (0..3) |i| {
            result_u[i] = @intFromFloat(@as(f64, @floatFromInt(result_u[i])) * scalar);
        }
        return result_u;
    }
    return u * @as(@TypeOf(u), @splat(scalar));
}
pub fn div_scalar(u: anytype, scalar: anytype) @TypeOf(u) {
    switch (@typeInfo(@TypeOf(scalar))) {
        .int, .float, .comptime_int, .comptime_float => {},
        else => @compileError("scalar must be int or float"),
    }
    if (@typeInfo(@TypeOf(u[0])) != .float) {
        var result_u = u;
        inline for (0..3) |i| {
            result_u[i] = @intFromFloat(@as(f64, @floatFromInt(result_u[i])) / scalar);
        }
        return result_u;
    }

    return u / @as(@TypeOf(u), @splat(scalar));
}

pub fn random_vec(T: type) @Vector(3, T) {
    var result: @Vector(3, T) = undefined;

    switch (@typeInfo(T)) {
        .int => {
            inline for (0..3) |i| {
                result[i] = prng.random().intRangeAtMost(T, -100000, 100000);
            }
        },
        .float => {
            inline for (0..3) |i| {
                result[i] = prng.random().float(T) * 2.0 - 1.0;
            }
        },
        else => {
            @compileError("unsupport type");
        },
    }

    return unit_vector(result);
}

pub fn reflect(u: anytype, n: anytype) @TypeOf(u) {
    return u - mul_scalar(n, 2 * dot(u, n));
}

pub fn refract(u: anytype, n: anytype, eta_over_eta_prime: f64) @TypeOf(u) {
    const cos_theta = @min(dot(-u, n), 1.0);

    const perpendicular = mul_scalar(u + mul_scalar(n, cos_theta), eta_over_eta_prime);
    const parallel = mul_scalar(n, -std.math.sqrt(@abs(1.0 - length_squared(perpendicular))));

    return perpendicular + parallel;
}
