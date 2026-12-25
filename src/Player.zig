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

    if (!rl.isMouseButtonDown(.right)) b: {
        const px: usize = @intFromFloat(@floor(self.pos.x));
        const py: usize = @intFromFloat(@floor(self.pos.z));

        if (px <= 0 or py <= 0) break :b;

        var next_x = self.pos.x + move_vec.x;
        const player_hitbox_x: rl.Rectangle = .init(
            next_x - self.hitbox_size.x / 2,
            self.pos.z - self.hitbox_size.z / 2,
            self.hitbox_size.x,
            self.hitbox_size.z,
        );
        for (0..3) |y| for (0..3) |x| switch (world.grid[py + y - 1][px + x - 1]) {
            .vwall => {
                const tile_hitbox: rl.Rectangle = .init(
                    @floatFromInt(px + x - 1),
                    @floatFromInt(py + y - 1),
                    1,
                    1,
                );

                if (rl.checkCollisionRecs(player_hitbox_x, tile_hitbox)) {
                    if (move_vec.x > 0)
                        next_x = tile_hitbox.x - self.hitbox_size.x / 2
                    else if (move_vec.x < 0)
                        next_x = tile_hitbox.x + tile_hitbox.width + self.hitbox_size.x / 2;
                }
            },
            else => {},
        };

        self.pos.x = next_x;

        var next_z = self.pos.z + move_vec.y;
        const player_hitbox_z: rl.Rectangle = .init(
            self.pos.x - self.hitbox_size.x / 2,
            next_z - self.hitbox_size.z / 2,
            self.hitbox_size.x,
            self.hitbox_size.z,
        );
        for (0..3) |y| for (0..3) |x| switch (world.grid[py + y - 1][px + x - 1]) {
            .hwall => {
                const tile_hitbox: rl.Rectangle = .init(
                    @floatFromInt(px + x - 1),
                    @floatFromInt(py + y - 1),
                    1,
                    1,
                );

                if (rl.checkCollisionRecs(player_hitbox_z, tile_hitbox)) {
                    if (move_vec.y > 0)
                        next_z = tile_hitbox.y - self.hitbox_size.z / 2
                    else if (move_vec.y < 0)
                        next_z = tile_hitbox.y + tile_hitbox.height + self.hitbox_size.z / 2;
                }
            },
            else => {},
        };

        self.pos.z = next_z;
    } else {
        self.pos.x += move_vec.x;
        self.pos.z += move_vec.y;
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
