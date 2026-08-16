const std = @import("std");

const Ray = @import("../ray.zig").Ray;
const object_types = @import("object_types.zig");
const HitRecord = @import("../hit_record.zig").HitRecord;

pub const Object = ObjectSet(&object_types.modules);

fn shortName(comptime T: type) []const u8 {
    const full_name = @typeName(T);

    if (std.mem.lastIndexOfScalar(u8, full_name, '.')) |index| {
        return full_name[index + 1 ..];
    }

    return full_name;
}

fn ObjectSet(comptime modules: []const type) type {
    if (modules.len == 0)
        @compileError("ObjectSet cannot be empty");

    if (modules.len > 256)
        @compileError("ObjectSet currently supports at most 256 object types");

    const names: [modules.len][]const u8 = blk: {
        var result: [modules.len][]const u8 = undefined;

        for (modules, 0..) |Module, i| {
            if (!@hasDecl(Module, "Type"))
                @compileError(
                    @typeName(Module) ++ " must declare `pub const Type`",
                );

            if (!@hasDecl(Module, "hit"))
                @compileError(
                    @typeName(Module) ++ " must declare `pub fn hit`",
                );

            result[i] = shortName(Module);
        }

        break :blk result;
    };

    const tag_values: [modules.len]u8 = blk: {
        var result: [modules.len]u8 = undefined;

        for (0..modules.len) |i| {
            result[i] = @intCast(i);
        }

        break :blk result;
    };

    const field_types: [modules.len]type = blk: {
        var result: [modules.len]type = undefined;

        for (modules, 0..) |Module, i| {
            result[i] = Module.Type;
        }

        break :blk result;
    };

    const Tag = @Enum(
        u8,
        .exhaustive,
        &names,
        &tag_values,
    );

    const Payload = @Union(
        .auto,
        Tag,
        &names,
        &field_types,
        &@splat(.{}),
    );

    return struct {
        const Self = @This();

        payload: Payload,

        pub fn init(value: anytype) Self {
            const T = @TypeOf(value);

            inline for (modules, 0..) |Module, i| {
                if (T == Module.Type) {
                    return .{
                        .payload = @unionInit(
                            Payload,
                            names[i],
                            value,
                        ),
                    };
                }
            }

            @compileError(
                "unsupported object type: " ++ @typeName(T),
            );
        }

        pub inline fn hit(self: Self, ray_t_min: f64, ray_t_max: f64, ray: Ray) ?HitRecord {
            return switch (self.payload) {
                inline else => |object, tag| {
                    const Module = modules[@intFromEnum(tag)];

                    return Module.hit(object, ray_t_min, ray_t_max, ray);
                },
            };
        }
    };
}
