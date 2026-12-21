# frozen_string_literal: true

module ImGui
  class Fonts
    attr_reader :pointer

    def initialize(pointer)
      @pointer = pointer
    end

    def add_font_default
      ImGui.__send__(:guard_context!)
      Native.ImFontAtlas_AddFontDefault(pointer, nil)
    end

    def add_font(path, size: nil, merge: false)
      ImGui.__send__(:guard_context!)
      config = merge ? Native.ImFontConfig_ImFontConfig : nil
      Native::ImFontConfig.new(config)[:MergeMode] = true if config
      Native.ImFontAtlas_AddFontFromFileTTF(
        pointer,
        File.expand_path(path),
        size.nil? ? 0.0 : Float(size),
        config,
        nil
      )
    ensure
      Native.ImFontConfig_destroy(config) if config
    end

    def clear
      ImGui.__send__(:guard_context!)
      Native.ImFontAtlas_Clear(pointer)
    end
  end
end
