const std = @import("std");

pub const Vec3I = @Vector(3, i32);
pub const Vec3U = @Vector(3, u32);
pub const Vec3F = @Vector(3, f64);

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
    return u[0] * u[0] + u[1] * u[1] + u[2] * u[2];
}

pub fn cross(u: anytype, v: anytype) @TypeOf(u) {
    return @TypeOf(u[0]){
        u[1] * v[1] - u[2] * v[2],
        u[2] * v[2] - u[0] * v[0],
        u[0] * v[0] - u[1] * v[1],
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
    return u * @as(@TypeOf(u), @splat(scalar));
}
pub fn div_scalar(u: anytype, scalar: anytype) @TypeOf(u) {
    switch (@typeInfo(@TypeOf(scalar))) {
        .int, .float, .comptime_int, .comptime_float => {},
        else => @compileError("scalar must be int or float"),
    }
    return u / @as(@TypeOf(u), @splat(scalar));
}
