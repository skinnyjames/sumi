module Sumi
  class TooltipBubble < Hokusai::Block
    extend Sumi::Themed

    template <<~EOF
    [template]
      empty
    EOF

    uses(empty: Hokusai::Blocks::Empty)

    inject :theme

    computed! :label
    computed :alpha, default: 255, convert: proc(&:to_i)
    computed :font, default: nil

    themed :size,         :size_text_sm, convert: proc(&:to_i)
    themed :color,        :surface,      convert: Hokusai::Color
    themed :background,   :text,         convert: Hokusai::Color
    themed :border_color, :border_strong, convert: Hokusai::Color
    themed :rounding,     :shape_radius, convert: proc(&:to_f)
    themed :padding,      :size_control_pad, convert: Hokusai::Padding

    def render(canvas)
      x, y = canvas.x.round.to_f, canvas.y.round.to_f
      w, h = canvas.width.round.to_f, canvas.height.round.to_f
      tx = x + padding.left
      ty = (y + (h - size) / 2.0).round.to_f
      f = font
      bg, bc, tc, r, sz, bw = background, border_color, color, rounding, size, sumi_theme.shape_border
      a = alpha

      draw do
        sumi_bordered(x, y, w, h) do |c|
          c.radius = r
          c.color = Sumi.color(bg, a)
          c.border_color = Sumi.color(bc, a)
          c.border_width = bw
        end

        text(label.to_s, tx, ty) do |c|
          c.color = Sumi.color(tc, a)
          c.size = sz
          c.font = f if f
        end
      end

      yield canvas
    end
  end

  class Tooltip < Hokusai::Block
    extend Sumi::Themed
    include Sumi::Animated

    GAP = 8.0

    template <<~EOF
    [template]
      vblock.sumi_tooltip
        vblock { @hover="show" @mouseout="hide" }
          slot
        [if="visible"]
          bubble.sumi_tooltip_bubble { z="2" :alpha="alpha" :padding="padding" :zposition="zposition" :width="bw" :height="bh" :label="label" :font="user_font" }
    EOF

    uses(
      vblock: Hokusai::Blocks::Vblock,
      bubble: Sumi::TooltipBubble
    )

    inject :theme

    computed! :label
    computed :direction, default: :down, convert: proc(&:to_sym)
    computed :padding, default: [6.0, 12.0, 6.0, 12.0], convert: Hokusai::Padding

    themed :size, :size_text_sm, convert: proc(&:to_i)

    animate :hover_anim

    attr_reader :active, :bw, :bh, :zposition, :alpha

    def initialize(**args)
      @active = false
      @bw = @bh = 0.0
      @zposition = Hokusai::Boundary.default
      super
    end

    def show(_) = @active = true
    def hide(_) = @active = false
    def user_font = Hokusai.fonts.get(sumi_theme.font_body) || Hokusai.fonts.active
    def target = children&.first&.children&.first&.children&.first

    def before_layout(canvas)
      if (t = target)
        w = t.node.meta.get_prop(:width)
        h = t.node.meta.get_prop(:height)
        node.meta.set_prop(:width, w) if w
        node.meta.set_prop(:height, h) if h
      end

      return if label == @measured
      @measured = label
      w, h = user_font.measure(label.to_s, size)
      @bw = w + padding.width
      @bh = h + padding.height
    end
    
    def visible = @active || @ha.to_f > 0.01
    
    def render(canvas)
      @ha = hover_anim(@active ? 1 : 0)
      @alpha = (@ha * 255).round

      nudge = (1.0 - @ha) * 6.0
      
      th = canvas.height
      mid_x = (canvas.width - @bw) / 2.0
      mid_y = -(th + @bh) / 2.0

      top, left = case direction
        when :up    then [-(th + @bh + GAP), mid_x]
        when :left  then [mid_y, -(@bw + GAP)]
        when :right then [mid_y, canvas.width + GAP]
        else             [GAP, mid_x]
        end

      t, l = case direction
        when :up    then [top + nudge, left]
        when :down  then [top - nudge, left]
        when :left  then [top, left + nudge]
        else             [top, left - nudge]
        end
      @zposition = Hokusai::Boundary.new(t, 0.0, 0.0, l)
      yield canvas
    end
  end
end
