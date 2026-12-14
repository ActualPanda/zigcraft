const sdl3 = @import("sdl3");
const std = @import("std");
const gl = @import("zgl");

const FPS = 60;
const SCREEN_WIDTH = 640;
const SCREEN_HEIGHT = 480;

fn glLoader(_: @TypeOf(.{}), name: [:0]const u8) ?*const anyopaque {
    return sdl3.video.gl.getProcAddress(name);
}

const Shader = struct {
    program: gl.Program,

    fn new(allocator: std.mem.Allocator, io: std.Io, vertxPath: []const u8, fragmentPath: []const u8) !Shader {
        const vert = try loadShader(allocator, io, vertxPath, .vertex);
        defer gl.deleteShader(vert);

        if (validateShader(allocator, vertxPath, vert) == 0) {
            return Shader{ .program = .invalid };
        }

        const frag = try loadShader(allocator, io, fragmentPath, .fragment);
        defer gl.deleteShader(frag);

        if (validateShader(allocator, fragmentPath, frag) == 0) {
            return Shader{ .program = .invalid };
        }

        const program = gl.createProgram();
        gl.attachShader(program, vert);
        gl.attachShader(program, frag);
        gl.linkProgram(program);

        if (validateProgram(allocator, program) == 0) {
            return Shader{ .program = .invalid };
        }

        return Shader{ .program = program };
    }

    fn deinit(self: *const Shader) void {
        gl.deleteProgram(self.program);
    }

    fn use(self: *const Shader) void {
        gl.useProgram(self.program);
    }

    fn setInt(self: *const Shader, name: []const u8, value: i32) void {
        gl.uniform1i(gl.getUniformLocation(self.program, name), value);
    }
};

fn validateShader(allocator: std.mem.Allocator, file: []const u8, shader: gl.Shader) gl.Int {
    const status = gl.getShader(shader, .compile_status);
    if (status == 0) {
        const log = gl.getShaderInfoLog(shader, allocator) catch "Couldn't get error";
        std.debug.print("{s}: {s}\n", .{ file, log });
    }
    return status;
}

fn validateProgram(allocator: std.mem.Allocator, program: gl.Program) gl.Int {
    const status = gl.getProgram(program, .link_status);
    if (status == 0) {
        const log = gl.getProgramInfoLog(program, allocator) catch "Couldn't get error";
        std.debug.print("{s}", .{log});
    }
    return status;
}

fn loadShader(allocator: std.mem.Allocator, io: std.Io, path: []const u8, shaderType: gl.ShaderType) !gl.Shader {
    const file = try std.Io.Dir.cwd().openFile(io, path, .{});
    defer file.close(io);

    const stat = try file.stat(io);

    const buffer = try allocator.alloc(u8, stat.size);
    defer allocator.free(buffer);

    var file_reader = std.Io.File.reader(file, io, buffer);
    const input = &file_reader.interface;

    const contents = try input.readAllocAll(allocator, stat.size);
    const source = [_][]u8{contents[0..]};
    const shader = gl.createShader(shaderType);
    gl.shaderSource(shader, 1, &source);
    gl.compileShader(shader);

    return shader;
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

    const shader = try Shader.new(arena.allocator(), init.io, "./shaders/vert.glsl", "./shaders/frag.glsl");
    defer shader.deinit();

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

        shader.use();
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
