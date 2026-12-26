require_relative "./sumi/theme"
require_relative "./sumi/animation"

require_relative "./sumi/mixins/calc"
require_relative "./sumi/mixins/render"
require_relative "./sumi/mixins/themed"
require_relative "./sumi/mixins/editable"

require_relative "./sumi/models/date_model"
require_relative "./sumi/models/text_model"
require_relative "./sumi/models/text_layout"
require_relative "./sumi/models/text_layout2d"
require_relative "./sumi/models/form_item"

require_relative "./sumi/blocks/panel"
require_relative "./sumi/blocks/text"
require_relative "./sumi/blocks/text_field"
require_relative "./sumi/blocks/text_area"
require_relative "./sumi/blocks/field"
require_relative "./sumi/blocks/button"
require_relative "./sumi/blocks/switch"
require_relative "./sumi/blocks/checkbox"
require_relative "./sumi/blocks/radio"
require_relative "./sumi/blocks/icon"
require_relative "./sumi/blocks/list"
require_relative "./sumi/blocks/dropdown"
require_relative "./sumi/blocks/tooltip"
require_relative "./sumi/blocks/slider"
require_relative "./sumi/blocks/datepicker"
require_relative "./sumi/blocks/datepicker_field"

module Sumi
  def self.theme
    @theme || Theme.default
  end

  def self.roundness(radius, w, h)
    s = w < h ? w : h
    s <= 0 ? 0.0 : Animated.clamp(radius * 2.0 / s)
  end

  def self.text_width(str, size)
    Hokusai.fonts.active.measure(str, size)[0]
  end

  def self.mix(a, b, t)
    Sumi::Animated.lerp_color(a, b, t)
  end

  def self.color(color, alpha)
    case color
    when Hokusai::Color then Hokusai::Color.new(color.r, color.g, color.b, alpha.to_i)
    else Hokusai::Color.new(color[0], color[1], color[2], alpha.to_i)
    end
  end
end

class Sumi::Provider < Hokusai::Block
  template <<-EOF
  [template]
    slot
  EOF

  computed :theme, default: nil
  provide :theme, :theme_or_default

  def theme_or_default
    theme || @theme ||= Sumi::Theme.default
  end
end
