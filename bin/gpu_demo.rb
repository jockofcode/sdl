require "sdl"

# A spinning, depth-tested, indexed cube drawn with SDL::GPU. Ships two
# copies of its shaders, and uses whichever the device accepts:
#   - Metal: MSL source, inline below (macOS).
#   - Vulkan: SPIR-V compiled from bin/shaders/cube.vert / cube.frag
#     (Linux, or macOS through MoltenVK — see the README). The .spv files
#     are committed; rerun bin/shaders/build.sh after editing the GLSL.
# Direct3D 12 (Windows) would need DXIL versions too.
#
#   spin run gpu_demo          # Esc or close the window to quit
#   spin run gpu_demo -- 120   # quit by itself after 120 frames

SDL::Log.open("/tmp/sdl.log")

# Same __dir__ asset-path pattern as image_demo.rb / audio_demo.rb.
SHADER_DIR = File.join(__dir__, "shaders")

SHADER_MSL = <<~MSL
  #include <metal_stdlib>
  using namespace metal;

  struct VertexIn {
    float3 position [[attribute(0)]];
    float3 color    [[attribute(1)]];
  };

  struct VertexOut {
    float4 position [[position]];
    float3 color;
  };

  struct Uniforms {
    float4x4 mvp;
  };

  vertex VertexOut vs_main(VertexIn in [[stage_in]],
                           constant Uniforms &u [[buffer(0)]]) {
    VertexOut out;
    out.position = u.mvp * float4(in.position, 1.0);
    out.color = in.color;
    return out;
  }

  fragment float4 fs_main(VertexOut in [[stage_in]]) {
    return float4(in.color, 1.0);
  }
MSL

# One quad per face, counter-clockwise seen from outside the cube; each
# vertex is x, y, z, r, g, b.
FACES = [
  # +X red
  [[1.0, -1.0, 1.0], [1.0, -1.0, -1.0], [1.0, 1.0, -1.0], [1.0, 1.0, 1.0], [0.9, 0.25, 0.2]],
  # -X cyan
  [[-1.0, -1.0, -1.0], [-1.0, -1.0, 1.0], [-1.0, 1.0, 1.0], [-1.0, 1.0, -1.0], [0.2, 0.8, 0.85]],
  # +Y green
  [[-1.0, 1.0, 1.0], [1.0, 1.0, 1.0], [1.0, 1.0, -1.0], [-1.0, 1.0, -1.0], [0.3, 0.85, 0.3]],
  # -Y magenta
  [[-1.0, -1.0, -1.0], [1.0, -1.0, -1.0], [1.0, -1.0, 1.0], [-1.0, -1.0, 1.0], [0.85, 0.3, 0.8]],
  # +Z blue
  [[-1.0, -1.0, 1.0], [1.0, -1.0, 1.0], [1.0, 1.0, 1.0], [-1.0, 1.0, 1.0], [0.25, 0.4, 0.95]],
  # -Z yellow
  [[1.0, -1.0, -1.0], [-1.0, -1.0, -1.0], [-1.0, 1.0, -1.0], [1.0, 1.0, -1.0], [0.95, 0.85, 0.2]],
]

def cube_vertices
  data = []
  FACES.each do |face|
    color = face[4]
    i = 0
    while i < 4
      corner = face[i]
      # Shade the corners a little so each face reads as a surface.
      shade = i == 2 ? 1.0 : 0.8
      data << corner[0] << corner[1] << corner[2]
      data << color[0] * shade << color[1] * shade << color[2] * shade
      i += 1
    end
  end
  data
end

def cube_indices
  idx = []
  f = 0
  while f < 6
    b = f * 4
    idx << b << b + 1 << b + 2 << b << b + 2 << b + 3
    f += 1
  end
  idx
end

def run_cube(window, device, max_frames)
  puts "GPU driver: #{device.driver}"

  if device.supports?(:msl)
    vs = SDL::GPU::Shader.new(device, SHADER_MSL, stage: :vertex, format: :msl,
                              entrypoint: "vs_main", uniform_buffers: 1)
    fs = SDL::GPU::Shader.new(device, SHADER_MSL, stage: :fragment, format: :msl,
                              entrypoint: "fs_main")
  elsif device.supports?(:spirv)
    vs = SDL::GPU::Shader.new(device, File.binread(File.join(SHADER_DIR, "cube.vert.spv")),
                              stage: :vertex, format: :spirv, entrypoint: "main", uniform_buffers: 1)
    fs = SDL::GPU::Shader.new(device, File.binread(File.join(SHADER_DIR, "cube.frag.spv")),
                              stage: :fragment, format: :spirv, entrypoint: "main")
  else
    puts "No shaders for this device: the demo has MSL and SPIR-V, it takes #{device.shader_formats.inspect}."
    return
  end
  unless vs.ok? && fs.ok?
    puts "Shader creation failed: #{LibSDL.SDL_GetError}"
    return
  end

  pipeline = SDL::GPU::GraphicsPipeline.build(device, vs, fs) do |p|
    p.vertex_buffer(0, pitch: 24)
    p.attribute(0, :float3, offset: 0)
    p.attribute(1, :float3, offset: 12)
    p.color_target(device.swapchain_format(window))
    p.depth(:d16)
    p.cull(:back)
  end
  vs.close
  fs.close

  vertices = SDL::GPU::Buffer.from_floats(device, cube_vertices)
  indices = SDL::GPU::Buffer.from_indices(device, cube_indices)

  depth = nil
  start = SDL::Screen.ticks
  frames = 0
  running = true
  while running
    while (event_type = SDL::Event.poll)
      if event_type == LibSDL::QUIT
        running = false
      elsif event_type == LibSDL::KEYDOWN && SDL::Event.key_sym == LibSDL::K_ESCAPE
        running = false
      end
    end

    t = (SDL::Screen.ticks - start) / 1000.0
    cmd = device.command_buffer
    target = cmd.swapchain_texture(window)
    if target
      # The swapchain is in pixels (2x the window size on a Retina
      # display); keep the depth buffer matched to it.
      if depth.nil? || depth.width != target.width || depth.height != target.height
        depth.close if depth
        depth = SDL::GPU::Texture.depth(device, target.width, target.height)
      end

      aspect = target.width.to_f / target.height.to_f
      proj = SDL::Mat4.perspective(Math::PI / 3.0, aspect, 0.1, 100.0)
      view = SDL::Mat4.look_at([0.0, 2.0, 5.0], [0.0, 0.0, 0.0], [0.0, 1.0, 0.0])
      model = SDL::Mat4.multiply(SDL::Mat4.rotation_y(t), SDL::Mat4.rotation_x(t * 0.7))
      mvp = SDL::Mat4.multiply(proj, SDL::Mat4.multiply(view, model))
      cmd.push_vertex_uniforms(0, mvp)

      cmd.render_pass(target, clear: [0.08, 0.08, 0.11, 1.0], depth: depth) do |pass|
        pass.bind_pipeline(pipeline)
        pass.bind_vertex_buffer(vertices)
        pass.bind_index_buffer(indices)
        pass.draw_indexed(36)
      end
    end
    cmd.submit

    frames += 1
    running = false if max_frames > 0 && frames >= max_frames
  end

  depth.close if depth
  indices.close
  vertices.close
  pipeline.close
end

max_frames = ARGV.length > 0 ? ARGV[0].to_i : 0
SDL::GPU::Screen.open("SDL GPU Cube", width: 800, height: 600, shader_formats: [:msl, :spirv]) do |window, device|
  run_cube(window, device, max_frames)
end
