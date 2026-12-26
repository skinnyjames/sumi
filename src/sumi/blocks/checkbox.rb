module Sumi
  class Checkbox < Hokusai::Block
    include Sumi::Calc
    include Sumi::Animated
    extend Sumi::Themed

    template do
      child(Hokusai::Blocks::Empty) do
        prop :cursor do
          "pointer"
        end

        on :click do
          toggle!
        end

        on :tap do
          toggle!
        end

        on :hover do
          @hovered = true
        end

        on :mouseout do
          @hovered = false
        end
      end
    end

    inject :theme

    computed :checked, default: nil
    computed :size, default: nil
    computed :rounding, default: 0.3, convert: proc(&:to_f)

    animate :check_anim, duration: 0.15, ease: :out_cubic
    animate :hover_anim, duration: 0.15

    def initialize(**args)
      super

      @checked = checked
    end

    inject :form_item

    def toggle!
      @checked = checked.nil? ? !@checked : !checked

      sync_checked

      form_item&.commit(@checked)
      emit("change", @checked)
    end

    def sync_checked
      return if checked.nil? || checked == @last_prop

      @last_prop = checked
      @checked = checked
    end

    def before_render(canvas)
      sync_checked
    end

    def compute_size
      case size
      when "sm" then w, h = 15.0, 15.0; @cw = 2.0
      when "lg" then w, h = 40.0, 40.0; @cw = 5.0
      else w, h = 24.0, 24.0; @cw = 3.0
      end

      @w, @h = w, h

      node.meta.set_prop(:width, w)
      node.meta.set_prop(:height, h)
    end

    def before_layout(canvas)
      compute_size
    end
    
    CHECK = [[0.24, 0.52], [0.42, 0.70], [0.76, 0.32]]

    def check_coords(x, y, s, t)
      a, b, c = CHECK.map { |px, py| [x + px * s, y + py * s] }
      l1 = Math.hypot(b[0] - a[0], b[1] - a[1])
      l2 = Math.hypot(c[0] - b[0], c[1] - b[1])
      d = t * (l1 + l2)

      if d <= l1
        k = d / l1
        [a, [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k]]
      else
        k = (d - l1) / l2
        [a, b, [b[0] + (c[0] - b[0]) * k, b[1] + (c[1] - b[1]) * k]]
      end
    end

    def render(canvas)
      ca = check_anim(@checked ? 1 : 0)
      ha = hover_anim(@hovered ? 1 : 0)

      hbg = Sumi.mix(sumi_theme.surface_field, sumi_theme.fill, ha)
      bg =  Sumi.mix(hbg, sumi_theme.text_muted, ca)
      bbg = Sumi.mix(sumi_theme.border, sumi_theme.text, ha)

      pts = check_coords(canvas.x, canvas.y, @w, ca)

      draw do
        # bg rect for outline
        rect(canvas.x, canvas.y, @w, @h) do |command|
          command.outline = Hokusai::Outline.convert(sumi_theme.shape_border)
          command.outline_color = bbg
          command.round = rounding
          command.color = bg
          command.trim_canvas(canvas)
        end

        unless ca.zero?
          polyline(pts) do |command|
            command.color = sumi_theme.surface
            command.width = @cw
          end
        end
      end

      yield canvas
    end
  end
end
