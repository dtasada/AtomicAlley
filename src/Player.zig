const std = @import("std");
const rl = @import("raylib");
const rcamera = @import("rcamera.zig");
const World = @import("world.zig").World;
const Self = @This();

pos: rl.Vector3,
model: rl.Model,
hitbox_size: rl.Vector3 = .init(0.7, 1.9, 0.4), // ts magic number ong do not change

pub fn init(pos: rl.Vector3, light_shader: rl.Shader) !Self {
    const model = try rl.loadModel("resources/models/dexter.obj");
    model.materials[0].shader = light_shader;

    return .{
        .pos = pos,
        .model = model,
    };
}

pub fn deinit(self: *Self) void {
    self.model.unload();
}

pub fn update(self: *Self, world: *const World, camera: *rl.Camera) void {
    var move_vec: rl.Vector2 = .zero();

    if (rl.isKeyDown(.w)) move_vec = move_vec.add(rl.Vector2.init(0, -1).rotate(std.math.pi * -(1.0 / 4.0)));
    if (rl.isKeyDown(.a)) move_vec = move_vec.add(rl.Vector2.init(0, -1).rotate(std.math.pi * -(3.0 / 4.0)));
    if (rl.isKeyDown(.s)) move_vec = move_vec.add(rl.Vector2.init(0, -1).rotate(std.math.pi * (3.0 / 4.0)));
    if (rl.isKeyDown(.d)) move_vec = move_vec.add(rl.Vector2.init(0, -1).rotate(std.math.pi * (1.0 / 4.0)));

    const speed: f32 = 0.14;
    move_vec = move_vec.normalize().scale(speed);

    if (rl.isMouseButtonDown(.right)) {
        self.pos.x += move_vec.x;
        self.pos.z += move_vec.y;
    } else {
        // Resolve horizontal movement (X).
        var next_x = self.pos.x + move_vec.x;

        const px: i64 = @intFromFloat(@floor(self.pos.x));
        const py: i64 = @intFromFloat(@floor(self.pos.z));

        for (0..5) |y| {
            const ty = py + @as(i64, @intCast(y)) - 2;
            if (ty < 0 or ty >= @as(i64, @intCast(world.grid.len))) continue;

            for (0..5) |x| {
                const tx = px + @as(i64, @intCast(x)) - 2;
                if (tx < 0 or tx >= @as(i64, @intCast(world.grid[@intCast(ty)].len))) continue;

                if (world.grid[@intCast(ty)][@intCast(tx)] != .vwall) continue;

                const tile_x: f32 = @floatFromInt(tx);
                const tile_z: f32 = @floatFromInt(ty);

                const half_width = self.hitbox_size.x / 2;
                const half_depth = self.hitbox_size.z / 2;

                const overlaps_z =
                    self.pos.z + half_depth > tile_z and
                    self.pos.z - half_depth < tile_z + 1;

                if (!overlaps_z) continue;

                if (move_vec.x > 0) {
                    if (self.pos.x + half_width <= tile_x and
                        next_x + half_width > tile_x)
                        next_x = @min(next_x, tile_x - half_width);
                } else if (move_vec.x < 0) {
                    if (self.pos.x - half_width >= tile_x + 1 and
                        next_x - half_width < tile_x + 1)
                        next_x = @max(next_x, tile_x + 1 + half_width);
                }
            }
        }

        self.pos.x = next_x;

        // Resolve vertical movement (Z).
        var next_z = self.pos.z + move_vec.y;

        // Recalculate the search origin after resolving X.
        const px_z: i64 = @intFromFloat(@floor(self.pos.x));
        const py_z: i64 = @intFromFloat(@floor(self.pos.z));

        for (0..5) |y| {
            const ty = py_z + @as(i64, @intCast(y)) - 2;
            if (ty < 0 or ty >= @as(i64, @intCast(world.grid.len))) continue;

            for (0..5) |x| {
                const tx = px_z + @as(i64, @intCast(x)) - 2;
                if (tx < 0 or tx >= @as(i64, @intCast(world.grid[@intCast(ty)].len))) continue;

                if (world.grid[@intCast(ty)][@intCast(tx)] != .hwall) continue;

                const tile_x: f32 = @floatFromInt(tx);
                const tile_z: f32 = @floatFromInt(ty);

                const half_width = self.hitbox_size.x / 2;
                const half_depth = self.hitbox_size.z / 2;

                const overlaps_x =
                    self.pos.x + half_width > tile_x and
                    self.pos.x - half_width < tile_x + 1;

                if (!overlaps_x) continue;

                if (move_vec.y > 0) {
                    if (self.pos.z + half_depth <= tile_z and
                        next_z + half_depth > tile_z)
                    {
                        next_z = @min(next_z, tile_z - half_depth);
                    }
                } else if (move_vec.y < 0) {
                    if (self.pos.z - half_depth >= tile_z + 1 and
                        next_z - half_depth < tile_z + 1)
                    {
                        next_z = @max(next_z, tile_z + 1 + half_depth);
                    }
                }
            }
        }

        self.pos.z = next_z;
    }

    const m: f32 = 0.2;
    const delta = rl.Vector3
        .init(self.pos.x - camera.target.x, 0, self.pos.z - camera.target.z)
        .scale(m);

    camera.position = camera.position.add(delta);
    camera.target = camera.target.add(delta);
}

pub fn draw(self: Self) void {
    const draw_pos: rl.Vector3 = .init(self.pos.x, self.pos.y - 0.3, self.pos.z);
    rl.drawModel(self.model, draw_pos, 0.3, .light_gray);
    rl.drawCubeWiresV(self.pos, self.hitbox_size, .red); // draw hitbox
}
