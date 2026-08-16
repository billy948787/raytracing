const std = @import("std");
const Object = @import("object/object.zig").Object;

pub const Scene = struct {
    objects: std.ArrayList(Object),
    allocator: std.mem.Allocator,

    const Self = @This();

    pub fn init(allocator: std.mem.Allocator) !Scene {
        return Scene{
            .objects = try std.ArrayList(Object).initCapacity(allocator, 10),
            .allocator = allocator,
        };
    }

    pub fn add_object(self: *Self, object: Object) !void {
        try self.objects.append(self.allocator, object);
    }
};
