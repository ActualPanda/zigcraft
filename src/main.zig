const sdl3 = @import("sdl3");
const std = @import("std");
const gl = @import("zgl");

const fps = 60;
const screen_width = 640;
const screen_height = 480;

fn glLoader(_: @TypeOf(.{}), name: [:0]const u8) ?*const anyopaque {
    return sdl3.video.gl.getProcAddress(name);
}

fn loadShader(gpa: std.mem.Allocator, io: std.Io, path: []const u8, shader_type: gl.ShaderType) !gl.Shader {
    const file = try std.Io.Dir.cwd().openFile(io, path, .{});
    defer file.close(io);

    const stat = try file.stat(io);

    const buffer = try gpa.alloc(u8, stat.size);
    defer gpa.free(buffer);

    var file_reader = std.Io.File.reader(file, io, buffer);
    const input = &file_reader.interface;

    const contents = try input.readAllocAll(gpa, stat.size);
    const source = [_][]u8{contents[0..]};
    const shader = gl.createShader(shader_type);
    gl.shaderSource(shader, 1, &source);
    gl.compileShader(shader);

    return shader;
}

pub fn main(init: std.process.Init) !void {
    defer sdl3.shutdown();

    // Initialize SDL with subsystems you need here.
    const init_flags = sdl3.InitFlags{ .video = true };
    try sdl3.init(init_flags);
    defer sdl3.quit(init_flags);

    try sdl3.video.gl.setAttribute(.context_major_version, 4);
    try sdl3.video.gl.setAttribute(.context_minor_version, 0);
    try sdl3.video.gl.setAttribute(.context_profile_mask, @backingInt(sdl3.video.gl.Profile.core));

    // Initial window setup.
    const window = try sdl3.video.Window.init("Hello SDL3", screen_width, screen_height, .{ .open_gl = true });
    defer window.deinit();

    const context = try sdl3.video.gl.Context.init(window);
    try context.makeCurrent(window);

    try gl.loadExtensions(.{}, glLoader);

    const program = gl.createProgram();
    {
        var arena: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
        defer arena.deinit();

        const vert = try loadShader(arena.allocator(), init.io, "./shaders/vert.glsl", .vertex);
        defer gl.deleteShader(vert);

        const frag = try loadShader(arena.allocator(), init.io, "./shaders/frag.glsl", .fragment);
        defer gl.deleteShader(frag);

        gl.attachShader(program, vert);
        gl.attachShader(program, frag);
        gl.linkProgram(program);
    }
    defer gl.deleteProgram(program);

    const vertices = [_]f32{
        //
        -0.5, -0.5, 0.0,
        //
        0.5,  -0.5, 0.0,
        //
        0.0,  0.5,  0.0,
    };

    const vao = gl.genVertexArray();
    gl.bindVertexArray(vao);

    const vbo = gl.genBuffer();
    gl.bindBuffer(vbo, .array_buffer);
    gl.bufferData(.array_buffer, f32, &vertices, .static_draw);
    gl.vertexAttribPointer(0, 3, .float, false, 3 * @sizeOf(f32), 0);
    gl.enableVertexAttribArray(0);
    gl.bindVertexArray(.invalid);

    // Useful for limiting the FPS and getting the delta time.
    var fps_capper = sdl3.extras.FramerateCapper(f32){ .mode = .{ .limited = fps } };

    try window.show();

    var quit = false;
    while (!quit) {
        // Delay to limit the FPS, returned delta time not needed.
        const dt = fps_capper.delay();
        _ = dt;

        gl.viewport(0, 0, screen_width, screen_height);
        gl.clearColor(0.2, 0.3, 0.3, 1.0);
        gl.clear(.{ .color = true });

        gl.useProgram(program);
        gl.bindVertexArray(vao);
        gl.drawArrays(.triangles, 0, 3);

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
