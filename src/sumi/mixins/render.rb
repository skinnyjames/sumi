module Sumi
  module Render
    DoubleRect = Struct.new(:radius, :color, :border_color, :border_width, :alpha)
    Rect = Struct.new(:radius, :color, :alpha)
    Text = Struct.new(:size, :color, :alpha) do
      attr_accessor :font
    end
    # Public: draws a themed, rounded rectangle
    # 
    # x - the x coordinate
    # y - the y coordinate
    # w - width
    # h - height
    # block - a callback to customize the rectangle
    # 
    # Returns nothing
    def sumi_rect(x, y, w, h)
      cmd = Sumi::Render::Rect.new(sumi_theme.shape_radius, sumi_theme.bg, 255)
      yield cmd if block_given?

      rect(x, y, w, h) do |command|
        command.color = (cmd.alpha == 255) ? cmd.color : Sumi.color(cmd.color, cmd.alpha)
        command.round = Sumi.roundness(cmd.radius, w, h)
      end
    end

    # Public: draws a round pill (used for Sumi::TextField etc)
    # 
    # x - the x coordinate
    # y - the y coordinate
    # w - width
    # h - height
    # block - a callback to customize the rectangle
    # 
    # Returns nothing
    def sumi_pill(x, y, w, h)
      sumi_rect(x, y, w, h) do |command|
        command.radius = sumi_theme.shape_radius
        yield command if block_given?
      end
    end

    # Public: draws a separator line
    # 
    # x - the x coordinate
    # y - the y coordinate
    # w - width
    # h - height (default 1.0)
    # block - a callback to customize the rectangle
    # 
    # Returns nothing
    def sumi_line(x, y, w, h = 1.0)
      sumi_rect(x, y, w, h) do |command|
        command.color = sumi_theme.divider

        yield command if block_given?
      end
    end

    # Public: draws a themed text label
    # 
    # str - the label text
    # x - the x coord
    # y - the y coord
    # block - a callback to customize the text
    #
    # Returns nothing
    def sumi_label(str, x, y, heading: false)
      cmd = Sumi::Render::Text.new(sumi_theme.size_text, sumi_theme.text, 255)
      cmd.font = sumi_theme.font_heading if heading 
      
      yield cmd if block_given?
    
      text(str, x.round.to_f, y.round.to_f) do |command|
        command.size = cmd.size
        command.color = (cmd.alpha == 255) ? cmd.color : Sumi.color(cmd.color, cmd.alpha)
      end
    end

    # Public: Draws a themed rounded rect with a thick bottom border
    # 
    # x - the x coord
    # y - the y coord
    # w - width
    # h - height
    # block - callback to style the rect
    # 
    # Returns nothing
    def sumi_bordered(x, y, w, h)
      cmd = Sumi::Render::DoubleRect.new(sumi_theme.shape_radius, sumi_theme.surface_field, sumi_theme.border, sumi_theme.shape_border, 255)
      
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

    # Public: Draws a themed rounded rect with a thick bottom border that flattens out
    # 
    #
    def sumi_raised(x, y, w, h, pressed: 0.0)
      cmd = Sumi::Render::DoubleRect.new(sumi_theme.shape_radius, sumi_theme.surface_field, sumi_theme.border, sumi_theme.shape_border,255)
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
end