// Static opaque geometry in projection-scaled camera space. Only the original
// view is valid because the host resolved visibility before packing.
pub fn draw(comptime NvVertex: type, comptime vertex_bytes: usize, dst: [*]volatile NvVertex, w: u32, h: u32, angle: f32, mode: u32) u32 {
    const Vertex = extern struct { x: f32, y: f32, z: f32, r: u8, g: u8, b: u8, pad: u8 };
    const data = @embedFile("corridor.bin");
    const count = data.len / @sizeOf(Vertex);
    if (data.len == 0 or data.len % 48 != 0 or count * @sizeOf(NvVertex) > vertex_bytes)
        @compileError("invalid corridor mesh or vertex budget exceeded");
    const vertices: [*]align(1) const Vertex = @ptrCast(data.ptr);
    const hw16 = @as(f32, @floatFromInt(w)) * 8;
    const hh16 = @as(f32, @floatFromInt(h)) * 8;
    const lx = @sin(angle) * 0.65;
    const ly = @cos(angle * 1.6) * 0.22;
    for (vertices[0..count], 0..) |v, i| {
        const iz = 1.0 / v.z;
        const x = v.x * iz;
        const y = v.y * iz;
        const dx = (x - lx) * 1.78;
        const dy = y - ly;
        const cone = @max(0.0, 1.0 - 3.5 * (dx * dx + dy * dy));
        const gain = if (mode == 7) (0.56 + 2.2 * cone * cone) / 255.0 else 1.0 / 255.0;
        dst[i] = .{
            .xs = @intFromFloat((1.0 + x) * hw16 + 0.5),
            .ys = @intFromFloat((1.0 - y) * hh16 + 0.5),
            .zs = 1.0 - iz,
            .inv_w = 1,
            .v0 = @min(1.0, @as(f32, @floatFromInt(v.b)) * gain),
            .v1 = @min(1.0, @as(f32, @floatFromInt(v.g)) * gain),
            .v2 = @min(1.0, @as(f32, @floatFromInt(v.r)) * gain),
        };
    }
    return count / 3;
}
