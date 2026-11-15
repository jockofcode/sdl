#version 450
// Vulkan (SPIR-V) fragment shader for bin/gpu_demo.rb. Rebuild the .spv
// with bin/shaders/build.sh after editing.

layout(location = 0) in vec3 v_color;
layout(location = 0) out vec4 frag_color;

void main() {
  frag_color = vec4(v_color, 1.0);
}
