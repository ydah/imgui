<h1 align="center">
  <a href="https://ydah.github.io/imgui/"><img src="docs/gem.svg" width="80" alt=""></a><br>
  imgui
</h1>

<p align="center">
  <a href="https://rubygems.org/gems/imgui"><img src="https://img.shields.io/gem/v/imgui?style=flat-square&amp;label=gem&amp;color=319e8c&amp;logo=rubygems&amp;logoColor=white" alt="RubyGems version"></a>
  <a href="imgui.gemspec"><img src="https://img.shields.io/badge/Ruby-3.2%2B-cc342d?style=flat-square&amp;logo=ruby&amp;logoColor=white" alt="Ruby &gt;= 3.2.0"></a>
  <a href="https://github.com/ydah/imgui/actions/workflows/main.yml"><img src="https://img.shields.io/github/actions/workflow/status/ydah/imgui/main.yml?style=flat-square&amp;branch=main&amp;label=CI" alt="CI status"></a>
</p>

<p align="center">
  <a href="https://ydah.github.io/imgui/">Website</a> · <a href="https://ydah.github.io/imgui/reference/">Reference Guide</a> · <a href="#installation">Installation</a>
</p>

Ruby bindings for [Dear ImGui](https://github.com/ocornut/imgui) through
[cimgui](https://github.com/cimgui/cimgui) and FFI. The binding targets Dear
ImGui 1.93.1 from the docking branch and is generated from cimgui metadata.
Version 2 freezes the idiomatic Ruby, DSL, backend, and ImPlot method
signatures in [`api/v2.json`](api/v2.json).

The API has three layers:

```ruby
ImGui::Native.igButton("OK", ImGui::Native::ImVec2.new) # generated C API
ImGui.button("OK")                                      # idiomatic Ruby API
ImGui.window("Debug") { ImGui.text("hello") }           # exception-safe DSL
```

## Installation

Add the gem to your bundle:

```bash
bundle add imgui-ruby
```

The source gem needs CMake and a C++17 compiler. Platform gems for x86_64 and
Arm64 Linux, Intel and Arm64 macOS, and x64 Windows contain a prebuilt
`libcimgui_ruby` and do not compile during installation. The only required
runtime dependency is `ffi`; `glfw-ruby`, `sdl3`, and `wgpu` (`~> 2.0`) are
optional and needed only by their respective backends.

To use a custom native build, set its full path before requiring the gem:

```bash
IMGUI_RUBY_LIB=/opt/imgui/libcimgui_ruby.so ruby app.rb
```

## Basic OpenGL/GLFW loop

```ruby
require "imgui"
require "glfw"

context = ImGui.create_context
io = ImGui.io
io.config_flags |= ImGui::ConfigFlags::DockingEnable
io.fonts.add_font("assets/NotoSansJP-Regular.ttf")
ImGui.style.font_size_base = 18

ImGui::Backends::Glfw.init_for_opengl(window.handle, install_callbacks: true)
ImGui::Backends::OpenGL3.init("#version 330")

until window.should_close?
  GLFW.poll_events
  ImGui::Backends::OpenGL3.new_frame
  ImGui::Backends::Glfw.new_frame
  ImGui.new_frame

  ImGui.window("Stats") do
    ImGui.text("fps: %.1f", io.framerate)
    ImGui.separator
    ImGui.button("Reset")
  end

  ImGui.render
  ImGui::Backends::OpenGL3.render_draw_data(ImGui.draw_data)
  window.swap_buffers
end

ImGui::Backends::OpenGL3.shutdown
ImGui::Backends::Glfw.shutdown
ImGui.destroy_context(context)
```

`ImGui.frame` performs the three `new_frame` calls, yields the UI block, then
renders DrawData. `ImGui.easy_loop` additionally owns the window loop and swaps
buffers when the window object supports it.

## Values and output arguments

Passing a Ruby value returns `[changed, value]`:

```ruby
changed, speed = ImGui.slider_float("Speed", speed, 0.0, 10.0)
changed, tint = ImGui.color_edit3("Tint", tint)
```

`ImGui::Value` owns stable native memory and is updated in place:

```ruby
speed = ImGui::Value.float(1.0)
open = ImGui::Value.bool(true)
name = ImGui::Value.text("Player", capacity: 256)

ImGui.slider_float("Speed", speed, 0.0, 10.0)
ImGui.checkbox("Open", open)
ImGui.input_text("Name", name)
```

The available types are `bool`, `int`, `float`, `vec2`, `vec3`, `vec4`, and
`text`.

## Block DSL

Begin/End pairs have different native contracts. The DSL calls the matching
End or Pop under the correct condition and uses `ensure`, so Ruby exceptions do
not corrupt the ImGui stack.

```ruby
ImGui.window("Inspector") do
  ImGui.menu_bar do
    ImGui.menu("File") { ImGui.menu_item("Close") }
  end

  ImGui.tree_node("Renderer") do
    ImGui.style_color(ImGui::Col::Text, [1, 0.4, 0.2, 1]) do
      ImGui.text("draw calls: %d", draw_calls)
    end
  end
end
```

Blockless calls return the native Begin result for manual control. Close them
with the matching method, such as `end_window`, `end_table`, `tree_pop`, or the
generic `close_scope`. A mismatched close raises `ImGui::StackError`.

## Fonts and retained strings

Fonts follow the dynamic font system of Dear ImGui 1.92. Glyphs are loaded on
demand, so any script works without glyph ranges, and the atlas never needs an
explicit build. `size:` is optional when adding a font; set the base size with
`ImGui.style.font_size_base` and scale every font with `font_scale_main` or
`font_scale_dpi`. Pass `merge: true` to merge an icon font into the previous
one. `ImGui.font` switches the font, the size, or both for a block; a size of
`0.0` keeps the current size and a `nil` font keeps the current font.

```ruby
fonts = ImGui.io.fonts
japanese = fonts.add_font("assets/NotoSansJP-Regular.ttf")
fonts.add_font("assets/icons.ttf", merge: true)
ImGui.style.font_size_base = 18

ImGui.font(japanese) { ImGui.text("こんにちは") }
ImGui.font(nil, size: 32.0) { ImGui.text("Large") }
```

Dear ImGui retains `IniFilename` and `LogFilename` pointers, so assign them
through `ImGui.ini_filename=` or the IO wrapper; imgui-ruby retains the backing
memory for the context lifetime.

```ruby
ImGui.ini_filename = "settings/imgui.ini"
ImGui.io.log_filename = nil
```

## Migrating from 1.x

Version 2 targets Dear ImGui 1.93.1 and ImPlot 1.2, and freezes its method
signatures in [`api/v2.json`](api/v2.json).

- `io.fonts.build` is removed. Renderer backends now create and update font
  textures inside `render_draw_data`. A headless application without a
  renderer sets `io.backend_flags |= ImGui::BackendFlags::RendererHasTextures`.
- `io.fonts.add_font_jp` and the `glyph_ranges:` option of `add_font` are
  removed. Use `add_font`; glyphs are loaded on demand.
- `ImGui::Backends::OpenGL3.create_fonts_texture` and `destroy_fonts_texture`
  are removed for the same reason.
- `ImGui.font(font)` keeps working and also accepts `size:`.
- `io.font_global_scale` now reads and writes `ImGui.style.font_scale_main`.
- `ImGui.set_window_font_scale` and `ImGui.set_color_edit_options` are removed
  because Dear ImGui removed them. Use `ImGui.font(nil, size: ...)` and
  `io.config_color_edit_flags`.
- The WGPU backend is built against wgpu-native v29 and needs the `wgpu` gem
  `~> 2.0` or another wgpu-native v29 runtime.

## Thread safety

Contexts are owned by the thread that first uses or creates them. Layer 2 and
the DSL raise `ImGui::ThreadError` when a context is used from another thread.
`ImGui.unsafe_allow_threads!` disables this guard for applications that provide
their own synchronization; `ImGui.enforce_thread_safety!` restores it.

## Backends

The native build can include GLFW, OpenGL3, and SDL3 wrappers. Select source
build backends with a comma-separated environment variable:

```bash
IMGUI_RUBY_BACKENDS=glfw,opengl3 bundle exec rake native:build
```

Backend symbols are resolved on first use, so a core-only library remains
usable for headless operation. Calling a backend omitted from the native
library raises `ImGui::BackendUnavailableError`. GLFW and SDL3 calls use a
validated runtime loader on every supported OS, so the native gem does not
link either optional library. WebGPU uses an explicit function table and does
not link against wgpu-native, but expects a runtime with the wgpu-native v29
ABI, such as the one bundled by the `wgpu` gem `~> 2.0`.

### SDL3

The SDL3 adapter supports OpenGL, Vulkan, D3D, Metal, SDL_Renderer, SDL_GPU,
and renderer-independent initialization. Forward each polled event before the
frame begins:

```ruby
require "sdl3"
require "imgui"

SDL3.init(SDL3::INIT_VIDEO | SDL3::INIT_GAMEPAD)
window = SDL3::Window.new("ImGui", 1280, 720)
context = ImGui.create_context

ImGui::Backends::SDL3.init_for_other(window.ptr)
ImGui::Backends::SDL3.set_gamepad_mode(:auto_first)

# SDL3 event loop:
# ImGui::Backends::SDL3.process_event(event.raw)
ImGui::Backends::SDL3.new_frame
ImGui.new_frame
ImGui.window("SDL3") { ImGui.text("ready") }
ImGui.render

ImGui::Backends::SDL3.shutdown
ImGui.destroy_context(context)
window.destroy
SDL3.quit
```

### WGPU and stagecraft-style renderers

`WGPU.init` accepts objects exposing `#handle`/`#to_ptr` and discovers the
wgpu-native function table from the device, or accepts `function_table:` or
`library_path:` explicitly. Passing an encoder and target view creates an
overlay render pass; passing an existing render pass records directly into it.

```ruby
ImGui::Backends::WGPU.init(
  device: renderer.device,
  queue: renderer.queue,
  render_target_format: renderer.surface_format,
  depth_format: nil,
  frames_in_flight: 3
)

renderer.on_after_render do |encoder, target_view|
  ImGui::Backends::WGPU.render_draw_data(ImGui.draw_data, encoder, target_view)
end
```

## ImPlot

ImPlot is opt-in at the Ruby level and shares the bundled native library:

```ruby
require "imgui/plot"

plot_context = ImPlot.create_context
ImPlot.plot("Frame time") do
  ImPlot.setup_axes("frame", "ms")
  ImPlot.plot_line("CPU", [4.1, 3.8, 5.0, 4.4])
  ImPlot.plot_scatter("samples", [4.1, 3.8], xs: [1.0, 2.0])
end
ImPlot.destroy_context(plot_context)
```

Line, scatter, stairs, bars, and histogram helpers accept Ruby numeric arrays.

## Development

Native dependency sources are not stored in Git. Their revisions and SHA-256
checksums are pinned in `generator/native-dependencies.yml`; the first native
build or generation downloads a minimal snapshot into the ignored `tmp/vendor`
cache. Install dependencies, fetch the cache, then run the suites:

```bash
bundle install
bundle exec rake vendor:fetch
bundle exec rake vendor:verify
bundle exec rake
bundle exec rake native:spec
bundle exec rake native:audit
```

Regenerate all committed Native files and the snake_case Layer 2 surface with:

```bash
bundle exec rake generate
```

`vendor:fetch` uses a valid cache without network access and otherwise downloads
the pinned revisions. `vendor:verify` performs an offline file and checksum
audit, while `vendor:update` advances the configured upstream branches and
updates their checksums.

`native:spec` builds cimgui and executes two real headless frames.
`native:audit` builds every supported backend and attaches all generated
symbols. `native:integration` runs GLFW/OpenGL3, SDL3, and WGPU integration
frames when the optional gems and system libraries are installed. To build the
source gem use `bundle exec rake build`; `bundle exec rake gem:platform`
builds a gem containing the native library for the current platform. Source gem
packaging stages only the native files needed for an offline extension build;
platform gems contain no native source snapshots.

The weekly update workflow refreshes the dependency cache and lock data, regenerates the
bindings, and opens a pull request only after the compatibility and native
suites pass. Tagged releases build all platform gems and use RubyGems trusted
publishing; repository maintainers must register `release.yml` and the
`release` environment as a trusted publisher before the first release.

## License

imgui-ruby, Dear ImGui, and cimgui are available under the MIT License.
