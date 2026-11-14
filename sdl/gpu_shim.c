/* SDL3 GPU API shim — see sdl/gpu.rb for the Ruby side.
 *
 * Almost every SDL_GPU* call takes a create-info / binding struct by
 * pointer, which Spinel's FFI DSL can't build (no nested structs, no
 * by-value structs, no arrays of pointers). Each wrapper below takes plain
 * scalars and fills the struct on the C stack. The graphics pipeline, whose
 * create-info has variable-length vertex-buffer/attribute/color-target
 * arrays, goes through a heap-allocated descriptor (SdlGpuPipelineDesc)
 * that Ruby fills one call at a time and then hands to
 * sdl_gpu_create_graphics_pipeline.
 *
 * Calls whose arguments are already scalars/pointers (SDL_CreateGPUDevice,
 * SDL_AcquireGPUCommandBuffer, SDL_DrawGPUPrimitives, the Release* family,
 * ...) are bound directly in ffi.rb and have no wrapper here.
 *
 * Float data arrives from Ruby as `const double *` (:float_array) and is
 * narrowed to the 32-bit floats every GPU buffer/uniform actually holds.
 */
#include <SDL3/SDL.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* ---- Shaders --------------------------------------------------------- */

void *sdl_gpu_create_shader(SDL_GPUDevice *device, const char *code, size_t code_size,
                            const char *entrypoint, int format, int stage,
                            int num_samplers, int num_storage_textures,
                            int num_storage_buffers, int num_uniform_buffers) {
    SDL_GPUShaderCreateInfo info;
    SDL_zero(info);
    info.code = (const Uint8 *)code;
    info.code_size = code_size;
    info.entrypoint = entrypoint;
    info.format = (SDL_GPUShaderFormat)format;
    info.stage = (SDL_GPUShaderStage)stage;
    info.num_samplers = (Uint32)num_samplers;
    info.num_storage_textures = (Uint32)num_storage_textures;
    info.num_storage_buffers = (Uint32)num_storage_buffers;
    info.num_uniform_buffers = (Uint32)num_uniform_buffers;
    return SDL_CreateGPUShader(device, &info);
}

void *sdl_gpu_create_compute_pipeline(SDL_GPUDevice *device, const char *code, size_t code_size,
                                      const char *entrypoint, int format,
                                      int num_samplers,
                                      int num_readonly_storage_textures,
                                      int num_readonly_storage_buffers,
                                      int num_readwrite_storage_textures,
                                      int num_readwrite_storage_buffers,
                                      int num_uniform_buffers,
                                      int threads_x, int threads_y, int threads_z) {
    SDL_GPUComputePipelineCreateInfo info;
    SDL_zero(info);
    info.code = (const Uint8 *)code;
    info.code_size = code_size;
    info.entrypoint = entrypoint;
    info.format = (SDL_GPUShaderFormat)format;
    info.num_samplers = (Uint32)num_samplers;
    info.num_readonly_storage_textures = (Uint32)num_readonly_storage_textures;
    info.num_readonly_storage_buffers = (Uint32)num_readonly_storage_buffers;
    info.num_readwrite_storage_textures = (Uint32)num_readwrite_storage_textures;
    info.num_readwrite_storage_buffers = (Uint32)num_readwrite_storage_buffers;
    info.num_uniform_buffers = (Uint32)num_uniform_buffers;
    info.threadcount_x = (Uint32)threads_x;
    info.threadcount_y = (Uint32)threads_y;
    info.threadcount_z = (Uint32)threads_z;
    return SDL_CreateGPUComputePipeline(device, &info);
}

/* ---- Graphics pipeline descriptor ------------------------------------ */

#define SDL_GPU_SHIM_MAX_VBUFS   8
#define SDL_GPU_SHIM_MAX_ATTRS   16
#define SDL_GPU_SHIM_MAX_TARGETS 4

typedef struct {
    SDL_GPUGraphicsPipelineCreateInfo info;
    SDL_GPUVertexBufferDescription vbufs[SDL_GPU_SHIM_MAX_VBUFS];
    SDL_GPUVertexAttribute attrs[SDL_GPU_SHIM_MAX_ATTRS];
    SDL_GPUColorTargetDescription targets[SDL_GPU_SHIM_MAX_TARGETS];
} SdlGpuPipelineDesc;

/* Defaults: triangle list, filled, no culling, counter-clockwise front
   faces, 1x MSAA, no depth target, no color targets (add at least one with
   sdl_gpu_pipeline_desc_color_target unless rendering depth-only). */
void *sdl_gpu_pipeline_desc_new(SDL_GPUShader *vertex_shader, SDL_GPUShader *fragment_shader) {
    SdlGpuPipelineDesc *d = (SdlGpuPipelineDesc *)SDL_calloc(1, sizeof(*d));
    if (!d) return NULL;
    d->info.vertex_shader = vertex_shader;
    d->info.fragment_shader = fragment_shader;
    d->info.primitive_type = SDL_GPU_PRIMITIVETYPE_TRIANGLELIST;
    d->info.rasterizer_state.fill_mode = SDL_GPU_FILLMODE_FILL;
    d->info.rasterizer_state.cull_mode = SDL_GPU_CULLMODE_NONE;
    d->info.rasterizer_state.front_face = SDL_GPU_FRONTFACE_COUNTER_CLOCKWISE;
    d->info.multisample_state.sample_count = SDL_GPU_SAMPLECOUNT_1;
    return d;
}

void sdl_gpu_pipeline_desc_free(void *desc) {
    SDL_free(desc);
}

/* Returns 0 if the descriptor's vertex-buffer table is full. */
intptr_t sdl_gpu_pipeline_desc_vertex_buffer(SdlGpuPipelineDesc *d, int slot, int pitch,
                                             int input_rate, int instance_step_rate) {
    Uint32 n = d->info.vertex_input_state.num_vertex_buffers;
    if (n >= SDL_GPU_SHIM_MAX_VBUFS) return 0;
    d->vbufs[n].slot = (Uint32)slot;
    d->vbufs[n].pitch = (Uint32)pitch;
    d->vbufs[n].input_rate = (SDL_GPUVertexInputRate)input_rate;
    d->vbufs[n].instance_step_rate = (Uint32)instance_step_rate;
    d->info.vertex_input_state.num_vertex_buffers = n + 1;
    return 1;
}

intptr_t sdl_gpu_pipeline_desc_vertex_attribute(SdlGpuPipelineDesc *d, int location, int buffer_slot,
                                                int format, int offset) {
    Uint32 n = d->info.vertex_input_state.num_vertex_attributes;
    if (n >= SDL_GPU_SHIM_MAX_ATTRS) return 0;
    d->attrs[n].location = (Uint32)location;
    d->attrs[n].buffer_slot = (Uint32)buffer_slot;
    d->attrs[n].format = (SDL_GPUVertexElementFormat)format;
    d->attrs[n].offset = (Uint32)offset;
    d->info.vertex_input_state.num_vertex_attributes = n + 1;
    return 1;
}

/* Adds a color target; returns its index (for
   sdl_gpu_pipeline_desc_color_blend), or -1 if the table is full. */
intptr_t sdl_gpu_pipeline_desc_color_target(SdlGpuPipelineDesc *d, int format) {
    Uint32 n = d->info.target_info.num_color_targets;
    if (n >= SDL_GPU_SHIM_MAX_TARGETS) return -1;
    SDL_zero(d->targets[n]);
    d->targets[n].format = (SDL_GPUTextureFormat)format;
    d->info.target_info.num_color_targets = n + 1;
    return (intptr_t)n;
}

intptr_t sdl_gpu_pipeline_desc_color_blend(SdlGpuPipelineDesc *d, int index,
                                           int src_color, int dst_color, int color_op,
                                           int src_alpha, int dst_alpha, int alpha_op) {
    if (index < 0 || (Uint32)index >= d->info.target_info.num_color_targets) return 0;
    SDL_GPUColorTargetBlendState *b = &d->targets[index].blend_state;
    b->enable_blend = true;
    b->src_color_blendfactor = (SDL_GPUBlendFactor)src_color;
    b->dst_color_blendfactor = (SDL_GPUBlendFactor)dst_color;
    b->color_blend_op = (SDL_GPUBlendOp)color_op;
    b->src_alpha_blendfactor = (SDL_GPUBlendFactor)src_alpha;
    b->dst_alpha_blendfactor = (SDL_GPUBlendFactor)dst_alpha;
    b->alpha_blend_op = (SDL_GPUBlendOp)alpha_op;
    return 1;
}

intptr_t sdl_gpu_pipeline_desc_color_write_mask(SdlGpuPipelineDesc *d, int index, int mask) {
    if (index < 0 || (Uint32)index >= d->info.target_info.num_color_targets) return 0;
    d->targets[index].blend_state.enable_color_write_mask = true;
    d->targets[index].blend_state.color_write_mask = (SDL_GPUColorComponentFlags)mask;
    return 1;
}

void sdl_gpu_pipeline_desc_primitive(SdlGpuPipelineDesc *d, int primitive_type) {
    d->info.primitive_type = (SDL_GPUPrimitiveType)primitive_type;
}

void sdl_gpu_pipeline_desc_rasterizer(SdlGpuPipelineDesc *d, int fill_mode, int cull_mode, int front_face) {
    d->info.rasterizer_state.fill_mode = (SDL_GPUFillMode)fill_mode;
    d->info.rasterizer_state.cull_mode = (SDL_GPUCullMode)cull_mode;
    d->info.rasterizer_state.front_face = (SDL_GPUFrontFace)front_face;
}

void sdl_gpu_pipeline_desc_depth(SdlGpuPipelineDesc *d, int format, int test, int write, int compare_op) {
    d->info.target_info.has_depth_stencil_target = true;
    d->info.target_info.depth_stencil_format = (SDL_GPUTextureFormat)format;
    d->info.depth_stencil_state.enable_depth_test = test != 0;
    d->info.depth_stencil_state.enable_depth_write = write != 0;
    d->info.depth_stencil_state.compare_op = (SDL_GPUCompareOp)compare_op;
}

void sdl_gpu_pipeline_desc_sample_count(SdlGpuPipelineDesc *d, int sample_count) {
    d->info.multisample_state.sample_count = (SDL_GPUSampleCount)sample_count;
}

void *sdl_gpu_create_graphics_pipeline(SDL_GPUDevice *device, SdlGpuPipelineDesc *d) {
    d->info.vertex_input_state.vertex_buffer_descriptions = d->vbufs;
    d->info.vertex_input_state.vertex_attributes = d->attrs;
    d->info.target_info.color_target_descriptions = d->targets;
    return SDL_CreateGPUGraphicsPipeline(device, &d->info);
}

/* ---- Resources ------------------------------------------------------- */

void *sdl_gpu_create_buffer(SDL_GPUDevice *device, int usage, int size) {
    SDL_GPUBufferCreateInfo info;
    SDL_zero(info);
    info.usage = (SDL_GPUBufferUsageFlags)usage;
    info.size = (Uint32)size;
    return SDL_CreateGPUBuffer(device, &info);
}

void *sdl_gpu_create_transfer_buffer(SDL_GPUDevice *device, int usage, int size) {
    SDL_GPUTransferBufferCreateInfo info;
    SDL_zero(info);
    info.usage = (SDL_GPUTransferBufferUsage)usage;
    info.size = (Uint32)size;
    return SDL_CreateGPUTransferBuffer(device, &info);
}

void *sdl_gpu_create_texture(SDL_GPUDevice *device, int type, int format, int usage,
                             int width, int height, int layers_or_depth,
                             int num_levels, int sample_count) {
    SDL_GPUTextureCreateInfo info;
    SDL_zero(info);
    info.type = (SDL_GPUTextureType)type;
    info.format = (SDL_GPUTextureFormat)format;
    info.usage = (SDL_GPUTextureUsageFlags)usage;
    info.width = (Uint32)width;
    info.height = (Uint32)height;
    info.layer_count_or_depth = (Uint32)layers_or_depth;
    info.num_levels = (Uint32)num_levels;
    info.sample_count = (SDL_GPUSampleCount)sample_count;
    return SDL_CreateGPUTexture(device, &info);
}

void *sdl_gpu_create_sampler(SDL_GPUDevice *device, int min_filter, int mag_filter, int mipmap_mode,
                             int address_u, int address_v, int address_w,
                             double max_anisotropy) {
    SDL_GPUSamplerCreateInfo info;
    SDL_zero(info);
    info.min_filter = (SDL_GPUFilter)min_filter;
    info.mag_filter = (SDL_GPUFilter)mag_filter;
    info.mipmap_mode = (SDL_GPUSamplerMipmapMode)mipmap_mode;
    info.address_mode_u = (SDL_GPUSamplerAddressMode)address_u;
    info.address_mode_v = (SDL_GPUSamplerAddressMode)address_v;
    info.address_mode_w = (SDL_GPUSamplerAddressMode)address_w;
    info.min_lod = 0.0f;
    info.max_lod = 1000.0f;
    if (max_anisotropy > 1.0) {
        info.enable_anisotropy = true;
        info.max_anisotropy = (float)max_anisotropy;
    }
    return SDL_CreateGPUSampler(device, &info);
}

/* ---- Mapped transfer-buffer access ----------------------------------- *
 * `mapped` is what SDL_MapGPUTransferBuffer returned; offsets are bytes.
 * Index arguments to the read helpers are element indices from `offset`. */

void sdl_gpu_write_f32(void *mapped, int offset, const double *values, size_t n) {
    float *dst = (float *)((Uint8 *)mapped + offset);
    for (size_t i = 0; i < n; i++) dst[i] = (float)values[i];
}

void sdl_gpu_write_u16(void *mapped, int offset, const int64_t *values, size_t n) {
    Uint16 *dst = (Uint16 *)((Uint8 *)mapped + offset);
    for (size_t i = 0; i < n; i++) dst[i] = (Uint16)values[i];
}

void sdl_gpu_write_u32(void *mapped, int offset, const int64_t *values, size_t n) {
    Uint32 *dst = (Uint32 *)((Uint8 *)mapped + offset);
    for (size_t i = 0; i < n; i++) dst[i] = (Uint32)values[i];
}

void sdl_gpu_write_u8(void *mapped, int offset, const int64_t *values, size_t n) {
    Uint8 *dst = (Uint8 *)mapped + offset;
    for (size_t i = 0; i < n; i++) dst[i] = (Uint8)values[i];
}

/* Raw bytes — `src` is a String's bytes (:binstr) or an IO::Buffer (:ptr). */
void sdl_gpu_write_bytes(void *mapped, int offset, const void *src, size_t n) {
    memcpy((Uint8 *)mapped + offset, src, n);
}

double   sdl_gpu_read_f32(void *mapped, int offset, int index) { return ((float *)((Uint8 *)mapped + offset))[index]; }
intptr_t sdl_gpu_read_u32(void *mapped, int offset, int index) { return ((Uint32 *)((Uint8 *)mapped + offset))[index]; }
intptr_t sdl_gpu_read_u16(void *mapped, int offset, int index) { return ((Uint16 *)((Uint8 *)mapped + offset))[index]; }
intptr_t sdl_gpu_read_u8(void *mapped, int offset, int index)  { return ((Uint8 *)mapped + offset)[index]; }

/* ---- Copy pass ------------------------------------------------------- */

void sdl_gpu_upload_to_buffer(SDL_GPUCopyPass *pass, SDL_GPUTransferBuffer *src, int src_offset,
                              SDL_GPUBuffer *dst, int dst_offset, int size, int cycle) {
    SDL_GPUTransferBufferLocation from = { src, (Uint32)src_offset };
    SDL_GPUBufferRegion to = { dst, (Uint32)dst_offset, (Uint32)size };
    SDL_UploadToGPUBuffer(pass, &from, &to, cycle != 0);
}

void sdl_gpu_download_from_buffer(SDL_GPUCopyPass *pass, SDL_GPUBuffer *src, int src_offset, int size,
                                  SDL_GPUTransferBuffer *dst, int dst_offset) {
    SDL_GPUBufferRegion from = { src, (Uint32)src_offset, (Uint32)size };
    SDL_GPUTransferBufferLocation to = { dst, (Uint32)dst_offset };
    SDL_DownloadFromGPUBuffer(pass, &from, &to);
}

void sdl_gpu_copy_buffer_to_buffer(SDL_GPUCopyPass *pass, SDL_GPUBuffer *src, int src_offset,
                                   SDL_GPUBuffer *dst, int dst_offset, int size, int cycle) {
    SDL_GPUBufferLocation from = { src, (Uint32)src_offset };
    SDL_GPUBufferLocation to = { dst, (Uint32)dst_offset };
    SDL_CopyGPUBufferToBuffer(pass, &from, &to, (Uint32)size, cycle != 0);
}

/* Uploads a w x h (x d) region of mip `mip_level`, layer `layer`. Tightly
   packed source rows (pixels_per_row = w) unless the caller says otherwise
   — 0 for pixels_per_row/rows_per_layer means "tightly packed" to SDL. */
void sdl_gpu_upload_to_texture(SDL_GPUCopyPass *pass, SDL_GPUTransferBuffer *src, int src_offset,
                               int pixels_per_row, int rows_per_layer,
                               SDL_GPUTexture *dst, int mip_level, int layer,
                               int x, int y, int z, int w, int h, int d, int cycle) {
    SDL_GPUTextureTransferInfo from;
    SDL_zero(from);
    from.transfer_buffer = src;
    from.offset = (Uint32)src_offset;
    from.pixels_per_row = (Uint32)pixels_per_row;
    from.rows_per_layer = (Uint32)rows_per_layer;
    SDL_GPUTextureRegion to = { dst, (Uint32)mip_level, (Uint32)layer,
                                (Uint32)x, (Uint32)y, (Uint32)z, (Uint32)w, (Uint32)h, (Uint32)d };
    SDL_UploadToGPUTexture(pass, &from, &to, cycle != 0);
}

void sdl_gpu_download_from_texture(SDL_GPUCopyPass *pass, SDL_GPUTexture *src, int mip_level, int layer,
                                   int x, int y, int z, int w, int h, int d,
                                   SDL_GPUTransferBuffer *dst, int dst_offset,
                                   int pixels_per_row, int rows_per_layer) {
    SDL_GPUTextureRegion from = { src, (Uint32)mip_level, (Uint32)layer,
                                  (Uint32)x, (Uint32)y, (Uint32)z, (Uint32)w, (Uint32)h, (Uint32)d };
    SDL_GPUTextureTransferInfo to;
    SDL_zero(to);
    to.transfer_buffer = dst;
    to.offset = (Uint32)dst_offset;
    to.pixels_per_row = (Uint32)pixels_per_row;
    to.rows_per_layer = (Uint32)rows_per_layer;
    SDL_DownloadFromGPUTexture(pass, &from, &to);
}

/* Loads an SDL_Surface (e.g. from IMG_Load) into a new sampled
   R8G8B8A8_UNORM texture in one go: converts to RGBA byte order, stages it
   through a transfer buffer, uploads on its own command buffer and submits.
   Generates a full mip chain when `mipmaps` is nonzero. Returns NULL on
   failure (SDL_GetError says why). The surface is not freed. */
void *sdl_gpu_texture_from_surface(SDL_GPUDevice *device, SDL_Surface *surface, int mipmaps) {
    if (!surface) return NULL;
    /* ABGR8888 is a packed-uint32 format: on little-endian hosts its bytes
       sit in memory as R,G,B,A — exactly R8G8B8A8_UNORM. */
    SDL_PixelFormat rgba = SDL_PIXELFORMAT_ABGR8888;
    SDL_Surface *conv = surface->format == rgba ? surface : SDL_ConvertSurface(surface, rgba);
    if (!conv) return NULL;

    Uint32 w = (Uint32)conv->w, h = (Uint32)conv->h;
    Uint32 levels = 1;
    if (mipmaps) {
        Uint32 m = w > h ? w : h;
        while (m > 1) { m >>= 1; levels++; }
    }

    SDL_GPUTextureCreateInfo tinfo;
    SDL_zero(tinfo);
    tinfo.type = SDL_GPU_TEXTURETYPE_2D;
    tinfo.format = SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM;
    tinfo.usage = SDL_GPU_TEXTUREUSAGE_SAMPLER | (levels > 1 ? SDL_GPU_TEXTUREUSAGE_COLOR_TARGET : 0);
    tinfo.width = w;
    tinfo.height = h;
    tinfo.layer_count_or_depth = 1;
    tinfo.num_levels = levels;
    tinfo.sample_count = SDL_GPU_SAMPLECOUNT_1;
    SDL_GPUTexture *tex = SDL_CreateGPUTexture(device, &tinfo);

    SDL_GPUTransferBuffer *tb = NULL;
    if (tex) {
        SDL_GPUTransferBufferCreateInfo binfo;
        SDL_zero(binfo);
        binfo.usage = SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD;
        binfo.size = w * h * 4;
        tb = SDL_CreateGPUTransferBuffer(device, &binfo);
    }

    bool ok = false;
    if (tb) {
        Uint8 *dst = (Uint8 *)SDL_MapGPUTransferBuffer(device, tb, false);
        if (dst) {
            for (Uint32 row = 0; row < h; row++)
                memcpy(dst + row * w * 4, (Uint8 *)conv->pixels + row * conv->pitch, w * 4);
            SDL_UnmapGPUTransferBuffer(device, tb);

            SDL_GPUCommandBuffer *cmd = SDL_AcquireGPUCommandBuffer(device);
            if (cmd) {
                SDL_GPUCopyPass *pass = SDL_BeginGPUCopyPass(cmd);
                SDL_GPUTextureTransferInfo from;
                SDL_zero(from);
                from.transfer_buffer = tb;
                SDL_GPUTextureRegion to;
                SDL_zero(to);
                to.texture = tex;
                to.w = w;
                to.h = h;
                to.d = 1;
                SDL_UploadToGPUTexture(pass, &from, &to, false);
                SDL_EndGPUCopyPass(pass);
                if (levels > 1) SDL_GenerateMipmapsForGPUTexture(cmd, tex);
                ok = SDL_SubmitGPUCommandBuffer(cmd);
            }
        }
        SDL_ReleaseGPUTransferBuffer(device, tb);
    }

    if (conv != surface) SDL_DestroySurface(conv);
    if (!ok && tex) {
        SDL_ReleaseGPUTexture(device, tex);
        tex = NULL;
    }
    return tex;
}

/* ---- Command buffers ------------------------------------------------- */

static Uint32 sdl_gpu_swapchain_w, sdl_gpu_swapchain_h;

/* Blocks until a swapchain texture is available (or the window can't
   present — minimized, occluded), then returns it. NULL with a successful
   call means "skip this frame's rendering, but still submit the command
   buffer"; sdl_gpu_swapchain_error tells the two NULL cases apart. */
static int sdl_gpu_swapchain_failed;

void *sdl_gpu_acquire_swapchain_texture(SDL_GPUCommandBuffer *cmd, SDL_Window *window) {
    SDL_GPUTexture *tex = NULL;
    sdl_gpu_swapchain_w = sdl_gpu_swapchain_h = 0;
    sdl_gpu_swapchain_failed = !SDL_WaitAndAcquireGPUSwapchainTexture(
        cmd, window, &tex, &sdl_gpu_swapchain_w, &sdl_gpu_swapchain_h);
    return tex;
}

intptr_t sdl_gpu_swapchain_width(void)  { return (intptr_t)sdl_gpu_swapchain_w; }
intptr_t sdl_gpu_swapchain_height(void) { return (intptr_t)sdl_gpu_swapchain_h; }
intptr_t sdl_gpu_swapchain_error(void)  { return (intptr_t)sdl_gpu_swapchain_failed; }

/* Uniform data as floats (a mat4 is 16 of them). SDL copies the data
   during the call, so a stack buffer is fine. */
#define SDL_GPU_SHIM_MAX_UNIFORM_FLOATS 1024

static void sdl_gpu_narrow(float *dst, const double *src, size_t n) {
    for (size_t i = 0; i < n; i++) dst[i] = (float)src[i];
}

intptr_t sdl_gpu_push_vertex_uniform_floats(SDL_GPUCommandBuffer *cmd, int slot, const double *values, size_t n) {
    if (n > SDL_GPU_SHIM_MAX_UNIFORM_FLOATS) return 0;
    float tmp[SDL_GPU_SHIM_MAX_UNIFORM_FLOATS];
    sdl_gpu_narrow(tmp, values, n);
    SDL_PushGPUVertexUniformData(cmd, (Uint32)slot, tmp, (Uint32)(n * sizeof(float)));
    return 1;
}

intptr_t sdl_gpu_push_fragment_uniform_floats(SDL_GPUCommandBuffer *cmd, int slot, const double *values, size_t n) {
    if (n > SDL_GPU_SHIM_MAX_UNIFORM_FLOATS) return 0;
    float tmp[SDL_GPU_SHIM_MAX_UNIFORM_FLOATS];
    sdl_gpu_narrow(tmp, values, n);
    SDL_PushGPUFragmentUniformData(cmd, (Uint32)slot, tmp, (Uint32)(n * sizeof(float)));
    return 1;
}

intptr_t sdl_gpu_push_compute_uniform_floats(SDL_GPUCommandBuffer *cmd, int slot, const double *values, size_t n) {
    if (n > SDL_GPU_SHIM_MAX_UNIFORM_FLOATS) return 0;
    float tmp[SDL_GPU_SHIM_MAX_UNIFORM_FLOATS];
    sdl_gpu_narrow(tmp, values, n);
    SDL_PushGPUComputeUniformData(cmd, (Uint32)slot, tmp, (Uint32)(n * sizeof(float)));
    return 1;
}

/* ---- Render pass ----------------------------------------------------- */

/* One color target (NULL color_tex for a depth-only pass) plus an
   optional depth target (NULL depth_tex for none). Covers the
   overwhelmingly common single-target case; MRT would need its own entry
   point. Clear values are only used when the matching load op is CLEAR. */
void *sdl_gpu_begin_render_pass(SDL_GPUCommandBuffer *cmd,
                                SDL_GPUTexture *color_tex, int load_op, int store_op,
                                double r, double g, double b, double a, int cycle,
                                SDL_GPUTexture *depth_tex, int depth_load_op, int depth_store_op,
                                double clear_depth, int depth_cycle) {
    SDL_GPUColorTargetInfo color;
    SDL_zero(color);
    color.texture = color_tex;
    color.load_op = (SDL_GPULoadOp)load_op;
    color.store_op = (SDL_GPUStoreOp)store_op;
    color.clear_color.r = (float)r;
    color.clear_color.g = (float)g;
    color.clear_color.b = (float)b;
    color.clear_color.a = (float)a;
    color.cycle = cycle != 0;

    SDL_GPUDepthStencilTargetInfo depth;
    SDL_zero(depth);
    depth.texture = depth_tex;
    depth.load_op = (SDL_GPULoadOp)depth_load_op;
    depth.store_op = (SDL_GPUStoreOp)depth_store_op;
    depth.stencil_load_op = SDL_GPU_LOADOP_DONT_CARE;
    depth.stencil_store_op = SDL_GPU_STOREOP_DONT_CARE;
    depth.clear_depth = (float)clear_depth;
    depth.cycle = depth_cycle != 0;

    return SDL_BeginGPURenderPass(cmd, color_tex ? &color : NULL, color_tex ? 1 : 0,
                                  depth_tex ? &depth : NULL);
}

void sdl_gpu_set_viewport(SDL_GPURenderPass *pass, double x, double y, double w, double h,
                          double min_depth, double max_depth) {
    SDL_GPUViewport vp = { (float)x, (float)y, (float)w, (float)h, (float)min_depth, (float)max_depth };
    SDL_SetGPUViewport(pass, &vp);
}

void sdl_gpu_set_scissor(SDL_GPURenderPass *pass, int x, int y, int w, int h) {
    SDL_Rect rect = { x, y, w, h };
    SDL_SetGPUScissor(pass, &rect);
}

void sdl_gpu_bind_vertex_buffer(SDL_GPURenderPass *pass, int slot, SDL_GPUBuffer *buffer, int offset) {
    SDL_GPUBufferBinding binding = { buffer, (Uint32)offset };
    SDL_BindGPUVertexBuffers(pass, (Uint32)slot, &binding, 1);
}

void sdl_gpu_bind_index_buffer(SDL_GPURenderPass *pass, SDL_GPUBuffer *buffer, int offset, int element_size) {
    SDL_GPUBufferBinding binding = { buffer, (Uint32)offset };
    SDL_BindGPUIndexBuffer(pass, &binding, (SDL_GPUIndexElementSize)element_size);
}

void sdl_gpu_bind_fragment_sampler(SDL_GPURenderPass *pass, int slot, SDL_GPUTexture *tex, SDL_GPUSampler *sampler) {
    SDL_GPUTextureSamplerBinding binding = { tex, sampler };
    SDL_BindGPUFragmentSamplers(pass, (Uint32)slot, &binding, 1);
}

void sdl_gpu_bind_vertex_sampler(SDL_GPURenderPass *pass, int slot, SDL_GPUTexture *tex, SDL_GPUSampler *sampler) {
    SDL_GPUTextureSamplerBinding binding = { tex, sampler };
    SDL_BindGPUVertexSamplers(pass, (Uint32)slot, &binding, 1);
}

void sdl_gpu_bind_vertex_storage_buffer(SDL_GPURenderPass *pass, int slot, SDL_GPUBuffer *buffer) {
    SDL_BindGPUVertexStorageBuffers(pass, (Uint32)slot, &buffer, 1);
}

void sdl_gpu_bind_fragment_storage_buffer(SDL_GPURenderPass *pass, int slot, SDL_GPUBuffer *buffer) {
    SDL_BindGPUFragmentStorageBuffers(pass, (Uint32)slot, &buffer, 1);
}

void sdl_gpu_set_blend_constants(SDL_GPURenderPass *pass, double r, double g, double b, double a) {
    SDL_FColor c = { (float)r, (float)g, (float)b, (float)a };
    SDL_SetGPUBlendConstants(pass, c);
}

/* ---- Compute pass ---------------------------------------------------- */

/* Up to one read-write storage texture and one read-write storage buffer
   (pass NULL for either to omit it) — read-only storage resources are
   bound afterward with sdl_gpu_bind_compute_storage_buffer/_texture. */
void *sdl_gpu_begin_compute_pass(SDL_GPUCommandBuffer *cmd,
                                 SDL_GPUTexture *rw_texture, int texture_cycle,
                                 SDL_GPUBuffer *rw_buffer, int buffer_cycle) {
    SDL_GPUStorageTextureReadWriteBinding tb;
    SDL_zero(tb);
    tb.texture = rw_texture;
    tb.cycle = texture_cycle != 0;
    SDL_GPUStorageBufferReadWriteBinding bb;
    SDL_zero(bb);
    bb.buffer = rw_buffer;
    bb.cycle = buffer_cycle != 0;
    return SDL_BeginGPUComputePass(cmd, rw_texture ? &tb : NULL, rw_texture ? 1 : 0,
                                   rw_buffer ? &bb : NULL, rw_buffer ? 1 : 0);
}

void sdl_gpu_bind_compute_storage_buffer(SDL_GPUComputePass *pass, int slot, SDL_GPUBuffer *buffer) {
    SDL_BindGPUComputeStorageBuffers(pass, (Uint32)slot, &buffer, 1);
}

void sdl_gpu_bind_compute_storage_texture(SDL_GPUComputePass *pass, int slot, SDL_GPUTexture *tex) {
    SDL_BindGPUComputeStorageTextures(pass, (Uint32)slot, &tex, 1);
}

void sdl_gpu_bind_compute_sampler(SDL_GPUComputePass *pass, int slot, SDL_GPUTexture *tex, SDL_GPUSampler *sampler) {
    SDL_GPUTextureSamplerBinding binding = { tex, sampler };
    SDL_BindGPUComputeSamplers(pass, (Uint32)slot, &binding, 1);
}

/* ---- Fences ---------------------------------------------------------- */

intptr_t sdl_gpu_wait_for_fence(SDL_GPUDevice *device, SDL_GPUFence *fence) {
    return (intptr_t)SDL_WaitForGPUFences(device, true, &fence, 1);
}
