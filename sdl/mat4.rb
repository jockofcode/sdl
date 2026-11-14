module SDL
  # 4x4 matrix helpers for 3D work with SDL::GPU. A matrix is a flat
  # 16-element Array<Float> in column-major order (element [col * 4 + row]),
  # the layout MSL's float4x4, GLSL's mat4 and HLSL's column_major
  # float4x4 all read from a uniform buffer — push one straight through
  # CommandBuffer#push_vertex_uniforms.
  #
  # Conventions: right-handed view space (camera looks down -Z), clip-space
  # depth 0..1 (what Metal, Vulkan and D3D12 all use), angles in radians.
  #
  #   proj  = SDL::Mat4.perspective(Math::PI / 3, aspect, 0.1, 100.0)
  #   view  = SDL::Mat4.look_at([0.0, 1.5, 4.0], [0.0, 0.0, 0.0], [0.0, 1.0, 0.0])
  #   model = SDL::Mat4.rotation_y(t)
  #   mvp   = SDL::Mat4.multiply(proj, SDL::Mat4.multiply(view, model))
  module Mat4
    def self.identity
      [1.0, 0.0, 0.0, 0.0,
       0.0, 1.0, 0.0, 0.0,
       0.0, 0.0, 1.0, 0.0,
       0.0, 0.0, 0.0, 1.0]
    end

    # a * b — applies b first, then a.
    def self.multiply(a, b)
      out = []
      col = 0
      while col < 4
        row = 0
        while row < 4
          sum = 0.0
          k = 0
          while k < 4
            sum += a[k * 4 + row] * b[col * 4 + k]
            k += 1
          end
          out << sum
          row += 1
        end
        col += 1
      end
      out
    end

    def self.translation(x, y, z)
      m = identity
      m[12] = x.to_f
      m[13] = y.to_f
      m[14] = z.to_f
      m
    end

    def self.scale(x, y, z)
      m = identity
      m[0] = x.to_f
      m[5] = y.to_f
      m[10] = z.to_f
      m
    end

    def self.rotation_x(angle)
      c = Math.cos(angle)
      s = Math.sin(angle)
      m = identity
      m[5] = c
      m[6] = s
      m[9] = -s
      m[10] = c
      m
    end

    def self.rotation_y(angle)
      c = Math.cos(angle)
      s = Math.sin(angle)
      m = identity
      m[0] = c
      m[2] = -s
      m[8] = s
      m[10] = c
      m
    end

    def self.rotation_z(angle)
      c = Math.cos(angle)
      s = Math.sin(angle)
      m = identity
      m[0] = c
      m[1] = s
      m[4] = -s
      m[5] = c
      m
    end

    # Right-handed perspective projection to 0..1 clip depth.
    # fov_y in radians; aspect = width / height.
    def self.perspective(fov_y, aspect, near, far)
      f = 1.0 / Math.tan(fov_y / 2.0)
      m = [0.0] * 16
      m[0] = f / aspect
      m[5] = f
      m[10] = far / (near - far)
      m[11] = -1.0
      m[14] = (near * far) / (near - far)
      m
    end

    # Right-handed orthographic projection to 0..1 clip depth.
    def self.orthographic(left, right, bottom, top, near, far)
      m = identity
      m[0] = 2.0 / (right - left)
      m[5] = 2.0 / (top - bottom)
      m[10] = 1.0 / (near - far)
      m[12] = (left + right) / (left - right)
      m[13] = (top + bottom) / (bottom - top)
      m[14] = near / (near - far)
      m
    end

    # View matrix for a camera at `eye` looking at `target`; each is a
    # 3-element Array<Float>.
    def self.look_at(eye, target, up)
      fx = target[0] - eye[0]
      fy = target[1] - eye[1]
      fz = target[2] - eye[2]
      fl = Math.sqrt(fx * fx + fy * fy + fz * fz)
      fx /= fl
      fy /= fl
      fz /= fl
      # s = normalize(f x up)
      sx = fy * up[2] - fz * up[1]
      sy = fz * up[0] - fx * up[2]
      sz = fx * up[1] - fy * up[0]
      sl = Math.sqrt(sx * sx + sy * sy + sz * sz)
      sx /= sl
      sy /= sl
      sz /= sl
      # u = s x f
      ux = sy * fz - sz * fy
      uy = sz * fx - sx * fz
      uz = sx * fy - sy * fx
      [sx, ux, -fx, 0.0,
       sy, uy, -fy, 0.0,
       sz, uz, -fz, 0.0,
       -(sx * eye[0] + sy * eye[1] + sz * eye[2]),
       -(ux * eye[0] + uy * eye[1] + uz * eye[2]),
       fx * eye[0] + fy * eye[1] + fz * eye[2],
       1.0]
    end
  end
end
