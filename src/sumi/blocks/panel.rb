module Sumi
  # Scrollable, clipped container for both desktop and touch.
  #
  # One source of truth: `offset`, in content pixels (0 = top).
  # Wheel, touch drag (with momentum), thumb drag and scroll_into_view all
  # just move it.
  #
  # Layout: an hblock holding the clipped content and a fixed-width column
  # for the scrollbar, so the bar area is a real block that gets events.
  class Panel < Hokusai::Block
    include Sumi::Calc
    extend Sumi::Themed

    template <<~EOF
    [template]
      hblock {
        :padding="outer_padding"
        @wheel="on_wheel"
        @tap="on_tapdown"
        @drag="on_drag"
        @taprelease="on_taprelease"
      }
        clipped { :auto="autoclip" :offset="offset" }
          dynamic { @size_updated="set_size" }
            slot
        empty.sumi_panel_scrollbar {
          cursor="pointer"
          :width="bar_room"
          @mousedown="on_mousedown"
          @click="on_click"
        }
    EOF

    uses(
      hblock: Hokusai::Blocks::Hblock,
      clipped: Hokusai::Blocks::Clipped,
      dynamic: Hokusai::Blocks::Dynamic,
      empty: Hokusai::Blocks::Empty
    )

    inject :theme

    themed :scroll_color, :border, convert: Hokusai::Color

    computed :background, default: nil, convert: Hokusai::Color
    computed :border_color, default: nil, convert: Hokusai::Color
    computed :border_width, default: 0.0, convert: proc(&:to_f)
    computed :radius, default: 0.0, convert: proc(&:to_f)
    computed :padding, default: [0.0, 0.0, 0.0, 0.0], convert: Hokusai::Padding
    computed :autoclip, default: true
    computed :scroll_width, default: 6.0, convert: proc(&:to_f)
    computed :scroll_inset, default: 6.0, convert: proc(&:to_f)
    computed :reserve_scroll, default: true        # keep room for the bar so content doesn't reflow
    computed :wheel_speed, default: 30.0, convert: proc(&:to_f)
    computed :friction, default: 0.9, convert: proc(&:to_f)

    provide :panel_control, :panel_control
    provide :panel_offset, :offset
    provide :panel_top, :view_top
    provide :panel_height, :view_height
    provide :panel_content_height, :content_height
    provide :panel_bounds, :panel_bounds
    provide :panel_autoclip, :autoclip

    attr_reader :offset, :view_top, :view_height, :content_height

    MIN_THUMB = 24.0
    GAP = 3.0

    def initialize(**args)
      @offset = 0.0
      @view_top = 0.0
      @view_height = 0.0
      @content_height = 0.0
      @bar_x = 0.0
      @velocity = nil
      @grab = nil
      super
    end

    def panel_control = self
    def panel_bounds = [@view_top, @view_height]   # [top, height]
    def max_offset = max(@content_height - @view_height, 0.0)
    def scrollable? = @content_height > @view_height + 0.5

    def scroll_to(o) = @offset = clamp(o.to_f, 0.0, max_offset)
    def scroll_by(d) = scroll_to(@offset + d)

    def outer_padding
      p = padding
      Hokusai::Padding.new(p.top, 0.0, p.bottom, p.left)
    end

    def bar_room
      bar = reserve_scroll || scrollable? ? scroll_width + GAP + scroll_inset : 0.0
      bar + padding.right + border_width
    end

    # item_top / item_bottom are on-screen y's (already offset), like ListItem passes.
    def scroll_into_view(item_top, item_bottom)
      top = item_top - @view_top + @offset
      bottom = item_bottom - @view_top + @offset
      if top < @offset
        scroll_to(top)
      elsif bottom > @offset + @view_height
        scroll_to(bottom - @view_height)
      end
    end

    def set_size(_, height)
      @content_height = height.to_f
      scroll_to(@offset)
      emit("content_height", @content_height + padding.height)
    end

    # --- desktop ---

    def on_wheel(event)
      return unless scrollable?
      @velocity = nil
      scroll_by(event.scroll * wheel_speed)
      event.stop
    end

    # Starts a thumb drag. The drag itself is driven from render using the
    # live input, so it keeps tracking when the pointer leaves the panel.
    def on_mousedown(event)
      return if @grab
      return unless scrollable? && event.left.down && on_thumb_track?(event.pos)
      @input = event.input
      ty, th = thumb
      @grab = event.pos.y - ty
      @grab = th / 2.0 unless @grab.between?(0.0, th)   # clicked the track: center thumb on pointer
      drag_thumb(event.pos.y)
      event.stop
    end

    def on_click(event)
      event.stop if scrollable? && on_thumb_track?(event.pos)
    end

    def update_grab
      mouse = @input.mouse
      return @grab = nil unless mouse.left.down
      drag_thumb(mouse.pos.y)
    end

    # --- touch ---

    def on_tapdown(event)
      @last_y = event.pos.y
      @last_t = Hokusai.monotonic
      @drag_v = 0.0
      @velocity = nil
    end

    def on_drag(event)
      return unless @last_y
      now = Hokusai.monotonic
      dt = now - @last_t
      delta = @last_y - event.pos.y

      if dt > 0.0001
        v = delta / dt
        @drag_v = 0.0 if @drag_v != 0.0 && (v > 0) != (@drag_v > 0)
        @drag_v = @drag_v * 0.3 + v * 0.7
      end

      @last_y, @last_t = event.pos.y, now
      scroll_by(delta)
    end

    def on_taprelease(_)
      @velocity = @drag_v * 0.016 if @drag_v && @drag_v.abs > 20.0
      @last_y = @last_t = nil
      @drag_v = 0.0
    end

    def momentum
      @velocity *= friction
      return @velocity = nil if @velocity.abs < 0.2
      before = @offset
      scroll_by(@velocity * 16.0)
      @velocity = nil if @offset == before   # hit an end
    end

    # --- thumb ---

    # Track runs inside the border, clear of the rounded corners.
    def track
      ti = max(scroll_inset, radius / 2.0)
      [@view_top + ti, @view_height - ti * 2]
    end

    def thumb
      top, len = track
      th = max(MIN_THUMB, len * @view_height / max(@content_height, 1.0))
      travel = len - th
      [top + (max_offset > 0 ? travel * @offset / max_offset : 0.0), th]
    end

    def on_thumb_track?(pos) = pos.x >= @bar_x - GAP && pos.y.between?(@view_top, @view_top + @view_height)

    def drag_thumb(y)
      top, len = track
      _, th = thumb
      travel = len - th
      return if travel <= 0
      scroll_to((y - @grab - top) / travel * max_offset)
    end

    def render(canvas)
      update_grab if @grab
      momentum if @velocity

      x, y = canvas.x.round.to_f, canvas.y.round.to_f
      w, h = canvas.width.round.to_f, canvas.height.round.to_f
      bg, bc, bw, r = background, border_color, border_width, radius
      clear = Hokusai::Color.new(0, 0, 0, 0)

      inner = canvas.dup
      inner.inset(padding)
      @view_top = inner.y
      @view_height = inner.height
      @bar_x = canvas.x + canvas.width - bw - scroll_inset - scroll_width

      if bg || (bc && bw > 0)
        draw do
          sumi_bordered(x, y, w, h) do |c|
            c.radius = r
            c.color = bg || clear
            c.border_color = bc || clear
            c.border_width = bw
          end
        end
      end

      if scrollable?
        ty, th = thumb
        bx, sw, sc = @bar_x, scroll_width, scroll_color
        draw do
          sumi_pill(bx, ty.round.to_f, sw, th.round.to_f) { |c| c.color = sc }
        end
      end

      yield canvas
    end
  end
end