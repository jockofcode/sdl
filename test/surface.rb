require "sdl"

# Covers the pixel round trip: SDL::Texture.from_pixels (an IO::Buffer of
# RGBA bytes -> texture), Renderer#read_pixels (the frame -> an
# SDL::Surface read back pixel by pixel), Font#render (text -> a readable
# Surface), and Renderer#save_screenshot / Surface#save (PNG and BMP).
SDL::Screen.open("Surface Test", width: 64, height: 64) do |window, renderer|
  # A 2x2 texture: red, green / blue, half-transparent white.
  px = IO::Buffer.new(16)
  bytes = [255, 0, 0, 255,  0, 255, 0, 255,  0, 0, 255, 255,  255, 255, 255, 128]
  i = 0
  while i < 16
    px.set_value(:U8, i, bytes[i])
    i += 1
  end
  tex = SDL::Texture.from_pixels(renderer, 2, 2, px)
  puts tex != nil
  puts tex.width
  puts tex.height
  tex.scale_mode = :linear
  tex.blend_mode = :blend

  # Each texel drawn as a 4x4 block on black, so filtering can't blur the
  # samples taken from the middle of each block below.
  tex.scale_mode = :nearest
  renderer.draw_color(0, 0, 0, 255)
  renderer.clear
  renderer.draw_texture(tex, 0, 0, w: 8, h: 8)

  shot = renderer.read_pixels
  puts shot != nil
  puts shot.width
  puts shot.height
  p shot.pixel(1, 1)
  p shot.pixel(5, 1)
  p shot.pixel(1, 5)
  # White at alpha 128 over black: about half grey.
  q = shot.pixel(5, 5)
  puts q[0] > 120 && q[0] < 136
  p shot.pixel(-1, 0)
  shot.close

  dir = File.join(__dir__, "..", "build")
  png = File.join(dir, "surface_test.png")
  bmp = File.join(dir, "surface_test.bmp")
  puts renderer.save_screenshot(png)
  puts File.exist?(png)
  puts renderer.save_screenshot(bmp)
  puts File.exist?(bmp)
  File.delete(png)
  File.delete(bmp)
  tex.close

  font = SDL::Font.bundled(SDL::Fonts::VT323_NAME, 24)
  text = font.render("Hi")
  puts text != nil
  w = font.measure("Hi")[0]
  puts text.width == w
  puts text.height > 0
  # Some pixel of "Hi" is inked, and the corner is clear.
  inked = false
  y = 0
  while y < text.height
    x = 0
    while x < text.width
      inked = true if text.alpha(x, y) > 200
      x += 1
    end
    y += 1
  end
  puts inked
  puts text.alpha(0, 0)
  text.close
  puts font.render("") == nil
  font.close
end
