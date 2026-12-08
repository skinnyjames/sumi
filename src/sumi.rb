require_relative "./sumi/theme"
require_relative "./sumi/commands"

class Hokusai::Blocks::Vblock < Hokusai::Block
  computed :justify, default: nil, convert: proc(&:to_sym)
  computed :align, default: nil, convert: proc(&:to_sym)
  computed :gap, default: nil, convert: proc(&:to_f)

  def before_render(canvas)
    canvas.justify = justify if justify
    canvas.align = align if align
    canvas.gap = gap if gap
  end
end

class Hokusai::Blocks::Hblock < Hokusai::Block
  computed :justify, default: nil, convert: proc(&:to_sym)
  computed :align, default: nil, convert: proc(&:to_sym)
  computed :gap, default: nil, convert: proc(&:to_f)

  def before_render(canvas)
    canvas.justify = justify if justify
    canvas.align = align if align
    canvas.gap = gap if gap
  end
end

module Sumi
  def self.theme
    @theme || Theme.default
  end

  module Commands
    def sumi_rect(x, y, w, h)
      cmd = Sumi::Commands::Rect.new(sumi_theme.shape_radius, sumi_theme.bg, 255)
      yield cmd if block_given?

      rect(x, y, w, h) do |command|
        command.color = (cmd.alpha == 255) ? cmd.color : Sumi.color(cmd.color, cmd.alpha)
        command.round = Sumi.roundness(cmd.radius, w, h)
      end
    end

    def sumi_pill(x, y, w, h)
      sumi_rect(x, y, w, h) do |command|
        command.radius = sumi_theme.shape_radius
        yield command if block_given?
      end
    end

    def sumi_line(x, y, w, h = 1.0)
      sumi_rect(x, y, w, h) do |command|
        command.color = sumi_theme.divider

        yield command if block_given?
      end
    end

    def sumi_label(str, x, y, heading: false)
      cmd = Sumi::Commands::Text.new(sumi_theme.size_text, sumi_theme.text, 255)
      cmd.font = sumi_theme.font_heading if heading 
      
      yield cmd if block_given?
    
      text(str, x.round.to_f, y.round.to_f) do |command|
        command.size = cmd.size
        command.color = (cmd.alpha == 255) ? cmd.color : Sumi.color(cmd.color, cmd.alpha)
      end
    end

    def sumi_bordered(x, y, w, h)
      cmd = Sumi::Commands::DoubleRect.new(sumi_theme.shape_radius, sumi_theme.surface_field, sumi_theme.border, sumi_theme.shape_border, 255)
      
      yield cmd if block_given?

      sumi_rect(x, y, w, h) do |command|
        command.radius = cmd.radius
        command.color = cmd.border_color
      end

      sumi_rect(x + cmd.border_width, y + cmd.border_width, w - (cmd.border_width * 2), h - (cmd.border_width * 2)) do |command|
        command.radius = cmd.radius >= sumi_theme.shape_radius ? sumi_theme.shape_radius : max(cmd.radius - cmd.border_width, 0.0)
        command.color = cmd.color
        command.alpha = cmd.alpha
      end
    end

    def sumi_raised(x, y, w, h, pressed: 0.0)
      cmd = Sumi::Commands::DoubleRect.new(sumi_theme.shape_radius, sumi_theme.surface_field, sumi_theme.border, sumi_theme.shape_border,255)
      yield cmd if block_given?

      sumi_rect(x, y + sumi_theme.shape_lift, w, h) do |command|
        command.radius = cmd.radius
        command.color = sumi_theme.shadow
      end

      sumi_bordered(x, y + pressed, w, h) do |command|
        command.radius = cmd.radius
        command.color = cmd.color
        command.border_color = cmd.border_color
        command.border_width = cmd.border_width
      end
    end

    # Sunset bands stacked inside a pill-shaped area; each band is its own pill,
    # inset to follow the curve (the stepped park-tee look).
    def sumi_stripes(x, y, w, h, alpha = 255)
      r = h / 2.0
      bh = h / sumi_theme.pattern_stripes.size
      cy = y + h / 2.0
      sumi_theme.pattern_stripes.each_with_index do |rgb, i|
        by = y + i * bh
        top = (by - cy).abs
        bottom = (by + bh - cy).abs
        dy = top < bottom ? top : bottom          # inner edge
        inset = r - Math.sqrt([r * r - dy * dy, 0.0].max)
        inset = 0.0 if inset < 0.0
        sumi_pill(x + inset, by, w, bh) do |command|
          command.color = rgb
          command.alpha = alpha
          yield command if block_given?
        end
      end
    end
  end

  module Calc
    def min(a, b) = a < b ? a : b
    def max(a, b) = a > b ? a : b
    def clamp(v, min, max) = (v < min ? min : (v > max ? max : v))
  end

  module Themed
    module InstanceMethods
      def sumi_theme
        theme ? theme : Sumi.theme
      end
    end

    def self.extended(klass)
      klass.include(InstanceMethods)
      klass.include(Commands)
      klass.include(Calc)
    end

    def themed(name, key, convert: nil)
      computed name, default: nil

      alias_method :"#{name}_prop", name

      define_method(name) do
        value = send(:"#{name}_prop")
        return sumi_theme.send(key).dup if value.nil?

        if convert && convert.is_a?(Proc)
          convert.call(value)
        elsif convert
          convert.send(:convert, value)
        else
          value
        end
      end
    end
  end
end

require_relative "./sumi/text_model"
require_relative "./sumi/text_layout"
require_relative "./sumi/text_layout2d"
require_relative "./sumi/editable"
require_relative "./sumi/animation"
require_relative "./sumi/pointer"
require_relative "./sumi/blocks/panel"
require_relative "./sumi/blocks/text"
require_relative "./sumi/blocks/text_field"
require_relative "./sumi/blocks/text_area"
require_relative "./sumi/form_item"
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

module Sumi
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