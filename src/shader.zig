const std = @import("std");
const gl = @import("zgl");
const zlm = @import("zlm").as(f32);

pub const Shader = struct {
    program: gl.Program,

    pub fn new(allocator: std.mem.Allocator, io: std.Io, vertxPath: []const u8, fragmentPath: []const u8) !Shader {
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

    pub fn deinit(self: *const Shader) void {
        gl.deleteProgram(self.program);
    }

    pub fn use(self: *const Shader) void {
        gl.useProgram(self.program);
    }

    pub fn setInt(self: *const Shader, name: [:0]const u8, value: i32) void {
        gl.uniform1i(gl.getUniformLocation(self.program, name), value);
    }

    pub fn setMat4(self: *const Shader, name: [:0]const u8, value: zlm.Mat4) void {
        gl.uniformMatrix4fv(gl.getUniformLocation(self.program, name), false, &.{value.fields});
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
