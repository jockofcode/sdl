#!/bin/sh
# Compiles the demo's GLSL shaders to the SPIR-V that SDL's Vulkan backend
# loads. The .spv outputs are committed, so this is only needed after
# editing a shader. Needs glslc (shaderc): `brew install shaderc`, or the
# `glslc` / `shaderc` package on Linux.
set -e
cd "$(dirname "$0")"
for src in cube.vert cube.frag; do
  glslc -O "$src" -o "$src.spv"
done
echo "built: cube.vert.spv cube.frag.spv"
