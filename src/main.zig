const sdl3 = @import("sdl3");
const std = @import("std");
const gl = @import("zgl");
const shader = @import("shader.zig");

const FPS = 60;
const SCREEN_WIDTH = 640;
const SCREEN_HEIGHT = 480;

fn glLoader(_: @TypeOf(.{}), name: [:0]const u8) ?*const anyopaque {
    return sdl3.video.gl.getProcAddress(name);
}

pub fn main(init: std.process.Init) !void {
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
        0.5, 0.5, 0.0, // top right
        0.5, -0.5, 0.0, // bottom right
        -0.5, -0.5, 0.0, // bottom left
        -0.5, 0.5, 0.0, // top left
    };
    const indices = [_]i32{
        0, 1, 3, // first triangle
        1, 2, 3, // second triangle
    };

    const vao = gl.genVertexArray();
    gl.bindVertexArray(vao);

    const vbo = gl.genBuffer();
    gl.bindBuffer(vbo, .array_buffer);
    gl.bufferData(.array_buffer, f32, &vertices, .static_draw);

    const ebo = gl.genBuffer();
    gl.bindBuffer(ebo, .element_array_buffer);
    gl.bufferData(.element_array_buffer, i32, &indices, .static_draw);

    gl.vertexAttribPointer(0, 3, .float, false, 3 * @sizeOf(f32), 0);
    gl.enableVertexAttribArray(0);
    gl.bindVertexArray(.invalid);

    // Useful for limiting the FPS and getting the delta time.
    var fps_capper = sdl3.extras.FramerateCapper(f32){ .mode = .{ .limited = FPS } };

    try window.show();

    var quit = false;
    while (!quit) {
        // Delay to limit the FPS, returned delta time not needed.
        const dt = fps_capper.delay();
        _ = dt;

        gl.viewport(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
        gl.clearColor(0.2, 0.3, 0.3, 1.0);
        gl.clear(.{ .color = true });

        defaultShader.use();
        gl.bindVertexArray(vao);
        gl.drawElements(.triangles, indices.len, .unsigned_int, 0);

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
