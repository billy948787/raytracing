const std = @import("std");

var prng: std.Random.DefaultPrng = .init(42);

pub fn random(T: type) T {
    var result: T = undefined;

    switch (@typeInfo(T)) {
        .int => {
            result = prng.random().intRangeAtMost(T, -100000, 100000);
        },
        .float => {
            result = prng.random().float(T) * 2.0 - 1.0;
        },
        else => {
            @compileError("unsupport type");
        },
    }

    return result;
}

pub fn random_interval(T: type, min: T, max: T) T {
    var result: T = undefined;

    switch (@typeInfo(T)) {
        .int => {
            result = prng.random().intRangeAtMost(T, min, min);
        },
        .float => {
            result = prng.random().float(T) * (max - min) + min;
        },
        else => {
            @compileError("unsupport type");
        },
    }

    return result;
}
