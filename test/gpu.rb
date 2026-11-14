require "sdl"

# SDL::GPU without any shaders, so it runs the same on every backend
# (Metal / Vulkan / D3D12): a headless device, a vertex buffer uploaded
# from Floats and read back through a buffer-to-buffer copy + download,
# an offscreen texture cleared by a render pass and read back pixel by
# pixel, and the SDL::Mat4 helpers 3D shaders are fed with.
LibSDL.SDL_Init(LibSDL::INIT_VIDEO)

puts SDL::GPU.drivers.length > 0
device = SDL::GPU::Device.new(shader_formats: [:msl, :spirv, :dxil])
puts device.ok?
puts device.shader_formats.length > 0
puts device.texture_format_supported?(:rgba8, usage: [:sampler, :color_target])

# Buffer round trip: upload -> copy to a second buffer -> download.
src = SDL::GPU::Buffer.from_floats(device, [1.5, -2.0, 3.25, 4.0], usage: [:vertex])
puts src.size
dst = SDL::GPU::Buffer.new(device, 16, usage: [:vertex])
readback = SDL::GPU::TransferBuffer.new(device, 16, download: true)
cmd = device.command_buffer
cmd.copy_pass do |copy|
  copy.copy_buffer(src, dst)
  copy.download_buffer(dst, readback)
end
fence = cmd.submit_with_fence
puts fence.wait
fence.close
puts readback.read_floats(4).inspect

# 16-bit indices.
indices = SDL::GPU::Buffer.from_indices(device, [0, 1, 2, 2, 3, 0])
puts indices.size

# Offscreen clear: a 4x4 RGBA8 target cleared to orange, read back.
target = SDL::GPU::Texture.create(device, 4, 4, format: :rgba8, usage: [:color_target, :sampler])
puts target.ok?
depth = SDL::GPU::Texture.depth(device, 4, 4)
puts depth.ok?
pixels = SDL::GPU::TransferBuffer.new(device, 4 * 4 * 4, download: true)
cmd = device.command_buffer
cmd.render_pass(target, clear: [1.0, 0.0, 1.0, 1.0], depth: depth) do |pass|
  pass.viewport(0, 0, 4, 4)
end
cmd.copy_pass { |copy| copy.download_texture(target, pixels) }
fence = cmd.submit_with_fence
puts fence.wait
fence.close
puts pixels.read_u8(4).inspect
puts pixels.read_u8(4, offset: 60).inspect

sampler = SDL::GPU::Sampler.new(device, filter: :nearest, address: :clamp)
puts sampler.ok?

# Mat4: column-major, multiply applies the right-hand matrix first.
m = SDL::Mat4.multiply(SDL::Mat4.translation(1, 2, 3), SDL::Mat4.scale(2, 2, 2))
puts m.inspect
puts SDL::Mat4.multiply(SDL::Mat4.identity, SDL::Mat4.identity) == SDL::Mat4.identity
proj = SDL::Mat4.perspective(Math::PI / 2, 1.0, 1.0, 10.0)
puts proj[0].round(4)
puts proj[10].round(4)
puts proj[14].round(4)
v = SDL::Mat4.look_at([0.0, 0.0, 5.0], [0.0, 0.0, 0.0], [0.0, 1.0, 0.0])
puts v.inspect

sampler.close
pixels.close
depth.close
target.close
indices.close
readback.close
dst.close
src.close
device.close
LibSDL.SDL_Quit
