const sdl3 = @import("sdl3");
const std = @import("std");
const gl = @import("zgl");

const fps = 60;
const screen_width = 640;
const screen_height = 480;

fn glLoader(_: @TypeOf(.{}), name: [:0]const u8) ?*const anyopaque {
    return sdl3.video.gl.getProcAddress(name);
}

pub fn main() !void {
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

    // Useful for limiting the FPS and getting the delta time.
    var fps_capper = sdl3.extras.FramerateCapper(f32){ .mode = .{ .limited = fps } };

    try window.show();

    var quit = false;
    while (!quit) {
        // Delay to limit the FPS, returned delta time not needed.
        const dt = fps_capper.delay();
        _ = dt;

        gl.viewport(0, 0, 800, 600);
        gl.clearColor(0.9, 0.01, 0.01, 1.0);
        gl.clear(.{ .color = true });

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
