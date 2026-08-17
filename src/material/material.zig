const std = @import("std");

const Ray = @import("../ray.zig").Ray;
const HitRecord = @import("../hit_record.zig").HitRecord;
const ScatterResult = @import("scatter_result.zig").ScatterResult;
const material_types = @import("material_types.zig");

pub const Material = MaterialSet(&material_types.modules);

fn shortName(comptime T: type) []const u8 {
    const full_name = @typeName(T);

    if (std.mem.lastIndexOfScalar(u8, full_name, '.')) |index| {
        return full_name[index + 1 ..];
    }

    return full_name;
}

fn MaterialSet(comptime modules: []const type) type {
    if (modules.len == 0)
        @compileError("MaterialSet cannot be empty");

    if (modules.len > 256)
        @compileError("MaterialSet currently supports at most 256 material types");

    const names: [modules.len][]const u8 = blk: {
        var result: [modules.len][]const u8 = undefined;

        for (modules, 0..) |Module, i| {
            if (!@hasDecl(Module, "Type"))
                @compileError(
                    @typeName(Module) ++ " must declare `pub const Type`",
                );

            if (!@hasDecl(Module, "scatter"))
                @compileError(
                    @typeName(Module) ++ " must declare `pub fn scatter`",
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
                "unsupported material type: " ++ @typeName(T),
            );
        }

        pub inline fn scatter(
            self: Self,
            ray_in: Ray,
            hit_record: HitRecord,
        ) ?ScatterResult {
            return switch (self.payload) {
                inline else => |material, tag| {
                    const Module = modules[@intFromEnum(tag)];

                    return Module.scatter(
                        material,
                        ray_in,
                        hit_record,
                    );
                },
            };
        }
    };
}
