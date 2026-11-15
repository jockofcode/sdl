#version 450
// Vulkan (SPIR-V) vertex shader for bin/gpu_demo.rb; the MSL version is
// inline in the demo. SDL's SPIR-V binding layout puts vertex-stage
// uniform buffers in descriptor set 1 (see SDL_CreateGPUShader).
// Rebuild the .spv with bin/shaders/build.sh after editing.

layout(location = 0) in vec3 position;
layout(location = 1) in vec3 color;

layout(location = 0) out vec3 v_color;

layout(set = 1, binding = 0) uniform Uniforms {
  mat4 mvp;
};

void main() {
  gl_Position = mvp * vec4(position, 1.0);
  v_color = color;
}
