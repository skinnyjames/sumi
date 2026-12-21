module Sumi
  class Button < Hokusai::Block
    include Sumi::Animated
    extend Sumi::Themed

    template do
      child(Hokusai::Blocks::Empty) do
        prop :cursor do
          "pointer"
        end

        on :hover do |event|
          @hover = true
        end

        on :mousedown do |event|
          @pressed = true if event.left.down
        end

        on :mouseup do |event|
          @pressed = false if event.left.up
        end

        on :mouseout do |event|
          @hover = false
          @pressed = false
        end

        on :click do |event|
          emit("click", event)
        end

        on :tap do |event|
          emit("tap", event)
        end
      end
    end

    inject :theme

    themed :rounding, :shape_radius

    computed! :content
    computed :size, default: "med"
    computed :variant, default: "outline"

    computed :background, default: nil, convert: Hokusai::Color
    computed :color, default: nil, convert: Hokusai::Color

    animate :hover_anim, duration: 0.15
    animate :press_anim, duration: 0.08
    

    FONT_SIZES = { "sm" => 13, "med" => 15, "lg" => 17 }
    PAD_X = { "sm" => 10.0, "med" => 14.0, "lg" => 18.0 }

    def before_layout(parent)
      fs = font_size
      tw = Hokusai.fonts.active.measure(content.to_s, fs)[0]
      node.meta.set_prop(:width, tw + PAD_X[size].to_f * 2)
      node.meta.set_prop(:height, sumi_theme.size_control)
    end

    def font_size = FONT_SIZES[size] || 15

    def render(canvas)
      x,y,w,h = canvas.x, canvas.y, canvas.width, canvas.height

      ha = hover_anim(@hover ? 1.0 : 0.0)
      pa = press_anim(@pressed ? 1.0 : 0.0)
      transparent = Hokusai::Color.new(0,0,0,0)

      case variant.to_s
      when "filled"
        has_border = true
        bg = Sumi.mix(sumi_theme.accent, sumi_theme.border_focus, ha)
        tc = sumi_theme.on_accent
      when "ghost"
        has_border = false
        bg = Sumi.mix(transparent, sumi_theme.border, ha)
        tc = sumi_theme.text
      else
        has_border = true
        bg = Sumi.mix(sumi_theme.surface_field, sumi_theme.bg, ha)
        tc = sumi_theme.text
      end

      draw do
        if has_border
          sumi_raised(x, y, w, h, pressed: pa * 2) do |command|
            command.color = bg
            command.border_color = sumi_theme.text
          end
        else
          rect(x, y, w, h) do |command|
            command.round = Sumi.roundness(sumi_theme.shape_radius, w, h)
            command.color = transparent
            command.outline = Hokusai::Outline.convert(sumi_theme.shape_border)
            command.outline_color = bg
          end
        end

        text(content, x + PAD_X[size].to_f, y.to_f + (h / 2.0) - font_size / 2.0) do |command|
          command.size = font_size
          command.color = tc
        end
      end
      
      yield canvas
    end

    # def render(canvas)
    #   ha = hover_anim(@hover ? 1.0 : 0.0)
    #   bw = sumi_theme.shape_border

    #   pa = press_anim(@pressed ? 1.0 : 0.0)
    #   inset = pa

    #   x = canvas.x
    #   y = canvas.y
    #   w = canvas.width
    #   h = canvas.height

    #   case variant
    #   when "filled"
    #     border = nil
    #     bg = background || sumi_theme.text
    #     tc = color || sumi_theme.bg
    #     hbg = Sumi.mix(bg, sumi_theme.text_muted, 0.35)
    #   when "ghost"
    #     border = nil
    #     bg = nil
    #     tc = color || sumi_theme.text
    #     hbg = sumi_theme.fill
    #   else
    #     border = color || sumi_theme.text
    #     bg = background || sumi_theme.surface
    #     tc = color || sumi_theme.text
    #     hbg = sumi_theme.fill
    #   end

    #   fill = bg ? Sumi.mix(bg, hbg, ha) : Hokusai::Color.new(hbg.r, hbg.g, hbg.b, (255 * ha).round)
    #   pressed_bg = Sumi.mix(hbg, sumi_theme.text_faint, 0.25)
    #   fill = Sumi.mix(fill, pressed_bg, pa)

    #   label = content.to_s
    #   fs = font_size
    #   tw = Hokusai.fonts.active.measure(label, fs)[0]
    #   tx = (x + ((w - tw) / 2.0))
    #   ty = (y + ((h - fs) / 2.0))

    #   draw do
    #     if border
    #       rect(x, y, w, h) do |command|
    #         command.round = rounding
    #         command.outline = Hokusai::Outline.new(bw, bw, bw, bw)
    #         command.outline_color = border_color
    #         command.color = fill
    #       end
    #     else
    #       rect(x, y, w, h) do |command|
    #         command.round = rounding
    #         command.color = fill
    #       end
    #     end

    #     text(label, tx, ty) do |command|
    #       command.size = fs
    #       command.color = tc
    #     end
    #   end

    #   yield canvas
    # end
  end
end