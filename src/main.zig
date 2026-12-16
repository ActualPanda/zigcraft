const sdl3 = @import("sdl3");
const std = @import("std");
const gl = @import("zgl");
const zlm = @import("zlm").as(f32);
const zstbi = @import("zstbi");
const shader = @import("shader.zig");

const FPS = 60;
const SCREEN_WIDTH = 640;
const SCREEN_HEIGHT = 480;

fn glLoader(_: @TypeOf(.{}), name: [:0]const u8) ?*const anyopaque {
    return sdl3.video.gl.getProcAddress(name);
}

pub fn main(init: std.process.Init) !void {
    try zstbi.init(init.gpa);
    defer zstbi.deinit();

    var image = try zstbi.Image.loadFromFile("assets/container.jpg", 0);
    defer image.deinit();

    defer sdl3.shutdown();

    // Initialize SDL with subsystems you need here.
    const initFlags = sdl3.InitFlags{ .video = true };
    try sdl3.init(initFlags);
    defer sdl3.quit(initFlags);

    try sdl3.video.gl.setAttribute(.context_major_version, 4);
    try sdl3.video.gl.setAttribute(.context_minor_version, 0);
    try sdl3.video.gl.setAttribute(.context_profile_mask, @backingInt(sdl3.video.gl.Profile.core));

    // Initial window setup.
    const window = try sdl3.video.Window.init("Hello SDL3", SCREEN_WIDTH, SCREEN_HEIGHT, .{ .open_gl = true });
    defer window.deinit();

    const context = try sdl3.video.gl.Context.init(window);
    try context.makeCurrent(window);

    try gl.loadExtensions(.{}, glLoader);

    var arena: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena.deinit();

    const defaultShader = try shader.Shader.new(arena.allocator(), init.io, "./shaders/vert.glsl", "./shaders/frag.glsl");
    defer defaultShader.deinit();

    const vertices = [_]f32{
        -1.0, -1.0, -1.0, 0.0, 0.0,
        1.0,  -1.0, -1.0, 1.0, 0.0,
        1.0,  1.0,  -1.0, 1.0, 1.0,
        1.0,  1.0,  -1.0, 1.0, 1.0,
        -1.0, 1.0,  -1.0, 0.0, 1.0,
        -1.0, -1.0, -1.0, 0.0, 0.0,
        //
        -1.0, -1.0, 1.0,  0.0, 0.0,
        1.0,  -1.0, 1.0,  1.0, 0.0,
        1.0,  1.0,  1.0,  1.0, 1.0,
        1.0,  1.0,  1.0,  1.0, 1.0,
        -1.0, 1.0,  1.0,  0.0, 1.0,
        -1.0, -1.0, 1.0,  0.0, 0.0,
        //
        -1.0, 1.0,  1.0,  1.0, 0.0,
        -1.0, 1.0,  -1.0, 1.0, 1.0,
        -1.0, -1.0, -1.0, 0.0, 1.0,
        -1.0, -1.0, -1.0, 0.0, 1.0,
        -1.0, -1.0, 1.0,  0.0, 0.0,
        -1.0, 1.0,  1.0,  1.0, 0.0,
        //
        1.0,  1.0,  1.0,  1.0, 0.0,
        1.0,  1.0,  -1.0, 1.0, 1.0,
        1.0,  -1.0, -1.0, 0.0, 1.0,
        1.0,  -1.0, -1.0, 0.0, 1.0,
        1.0,  -1.0, 1.0,  0.0, 0.0,
        1.0,  1.0,  1.0,  1.0, 0.0,
        //
        -1.0, -1.0, -1.0, 0.0, 1.0,
        1.0,  -1.0, -1.0, 1.0, 1.0,
        1.0,  -1.0, 1.0,  1.0, 0.0,
        1.0,  -1.0, 1.0,  1.0, 0.0,
        -1.0, -1.0, 1.0,  0.0, 0.0,
        -1.0, -1.0, -1.0, 0.0, 1.0,
        //
        -1.0, 1.0,  -1.0, 0.0, 1.0,
        1.0,  1.0,  -1.0, 1.0, 1.0,
        1.0,  1.0,  1.0,  1.0, 0.0,
        1.0,  1.0,  1.0,  1.0, 0.0,
        -1.0, 1.0,  1.0,  0.0, 0.0,
        -1.0, 1.0,  -1.0, 0.0, 1.0,
    };

    const cube_positions = [_]zlm.Vec3{
        zlm.vec3(0.0, 0.0, 0.0),
        zlm.vec3(2.0, 5.0, -15.0),
        zlm.vec3(-1.5, -2.2, 2.5),
        zlm.vec3(-3.8, -2.0, -12.3),
        zlm.vec3(2.4, -0.4, -2.5),
        zlm.vec3(-1.7, 3.0, -7.5),
        zlm.vec3(1.3, -2.0, -2.5),
        zlm.vec3(1.5, 2.0, -2.5),
        zlm.vec3(1.5, 0.2, -2.5),
        zlm.vec3(-1.3, 1.0, -1.5),
    };

    const vao = gl.genVertexArray();
    gl.bindVertexArray(vao);
    defer gl.deleteVertexArray(vao);

    const vbo = gl.genBuffer();
    gl.bindBuffer(vbo, .array_buffer);
    gl.bufferData(.array_buffer, f32, &vertices, .static_draw);

    gl.vertexAttribPointer(0, 3, .float, false, 5 * @sizeOf(f32), 0);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(1, 2, .float, false, 5 * @sizeOf(f32), 3 * @sizeOf(f32));
    gl.enableVertexAttribArray(1);
    gl.bindVertexArray(.invalid);

    const texture = gl.genTexture();
    defer gl.deleteTexture(texture);
    gl.bindTexture(texture, .@"2d");
    gl.texParameter(.@"2d", .wrap_s, .repeat);
    gl.texParameter(.@"2d", .wrap_t, .repeat);
    gl.texParameter(.@"2d", .min_filter, .linear_mipmap_linear);
    gl.texParameter(.@"2d", .mag_filter, .linear);
    gl.textureImage2D(.@"2d", 0, .rgb, image.width, image.height, .rgb, .unsigned_byte, @ptrCast(image.data));
    gl.generateMipmap(.@"2d");

    // Useful for limiting the FPS and getting the delta time.
    var fps_capper = sdl3.extras.FramerateCapper(f32){ .mode = .{ .limited = FPS } };

    try window.show();

    const view = zlm.Mat4.createTranslationXYZ(0.0, 0.0, -3.0);
    const proj = zlm.Mat4.createPerspective(zlm.toRadians(45.0), @as(f32, @floatFromInt(SCREEN_WIDTH)) / @as(f32, @floatFromInt(SCREEN_HEIGHT)), 0.1, 100.0);

    var cur_time: f32 = 0.0;
    var quit = false;
    while (!quit) {
        // Delay to limit the FPS, returned delta time not needed.
        const dt = fps_capper.delay();
        cur_time += dt;

        gl.enable(.depth_test);
        gl.viewport(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
        gl.clearColor(0.2, 0.3, 0.3, 1.0);
        gl.clear(.{ .color = true, .depth = true });

        gl.bindVertexArray(vao);
        defaultShader.use();
        defaultShader.setMat4("view", view);
        defaultShader.setMat4("proj", proj);
        gl.activeTexture(.texture_0);
        gl.bindTexture(texture, .@"2d");
        defaultShader.setInt("tex0", 0);
        for (cube_positions, 0..) |pos, i| {
            const angle = 20.0 * @as(f32, @floatFromInt(i));
            var model = zlm.Mat4.createAngleAxis(zlm.vec3(1.0, 0.3, 1.0), zlm.toRadians(angle));
            if (i % 3 == 0) {
                model = zlm.Mat4.mul(zlm.Mat4.createAngleAxis(zlm.vec3(0.0, 1.0, 0.0), cur_time), model);
            }
            model = zlm.Mat4.mul(model, zlm.Mat4.createTranslation(pos));
            defaultShader.setMat4("model", model);
            gl.drawArrays(.triangles, 0, 36);
        }
        // Event logic.
        while (sdl3.events.poll()) |event| {
            switch (event) {
                .quit => quit = true,
                .terminating => quit = true,
                else => {},
            }
        }

        try sdl3.video.gl.swapWindow(window);
    }
}
