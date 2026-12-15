#version 400 core

layout (location = 0) in vec3 aPos;
layout (location = 1) in vec2 aUV;

uniform mat4 proj;
uniform mat4 view;
uniform mat4 model;

out vec2 UV;

void main() {
  gl_Position = proj * view * model * vec4(aPos, 1.0);
  UV = aUV;
}
