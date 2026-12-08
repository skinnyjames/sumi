module Sumi
  class Slider < Hokusai::Block
    include Sumi::Calc
    include Sumi::Animated
    extend Sumi::Themed

    template <<~EOF
    [template]
      empty {
        cursor="pointer"
        @mousedown="press"
        @mousemove="drag"
        @mouseup="release"
      }
    EOF

    uses(empty: Hokusai::Blocks::Empty)

    inject :theme
    inject :form_item

    themed :fill,         :accent,        convert: Hokusai::Color
    themed :background,   :surface_field, convert: Hokusai::Color
    themed :border_color, :border,        convert: Hokusai::Color
    themed :knob_color,   :surface,       convert: Hokusai::Color
    themed :knob_border,  :border_strong, convert: Hokusai::Color

    computed :value, default: nil
    computed :min,   default: 0,   convert: proc(&:to_f)
    computed :max,   default: 100, convert: proc(&:to_f)
    computed :step,  default: 1,   convert: proc(&:to_f)
    computed :track, default: 8.0, convert: proc(&:to_f)
    computed :knob,  default: 22.0, convert: proc(&:to_f)

    animate :grab_anim, duration: 0.12

    def initialize(**args)
      @index = 0
      @sliding = false
      @track_x = @track_w = 0.0
      super
    end

    def track = @track ||= (sumi_theme.size_control * 0.26).round.to_f   # ≈ 12
    def knob  = @knob  ||= (sumi_theme.size_control * 0.56).round.to_f   # ≈ 26
    def value_at(i) = [min + i * step, max].min
    def x_at(i) = @track_x + @track_w * i / [steps_count - 1, 1].max.to_f
    def steps_count = ((max - min) / step).ceil + 1
    def index_of(v) = clamp(((v.to_f - min) / step).round, 0, steps_count - 1)

    def index_at(x)
      t = @track_w > 0 ? clamp((x - @track_x) / @track_w, 0.0, 1.0) : 0.0
      (t * (steps_count - 1)).round
    end

    def set_from(x)
      i = index_at(x)
      return if i == @index
      @index = i
      v = value_at(i)
      form_item&.change(v)
      emit("change", v)
    end

    def press(event)
      return unless event.left.down
      @sliding = true
      set_from(event.pos.x)
      event.stop
    end

    def drag(event)
      return unless @sliding
      return @sliding = false if event.left.up
      set_from(event.pos.x)
      event.stop
    end

    def release(event)
      return unless @sliding && event.left.up
      @sliding = false
      form_item&.commit(value_at(@index))
    end

    def sync_value
      return if value.nil? || value == @last_prop
      @last_prop = value
      @index = index_of(value)
    end

    def before_layout(canvas)
      @auto_h = node.meta.get_prop?(:height).nil? if @auto_h.nil?
      node.meta.set_prop(:height, sumi_theme.size_control) if @auto_h
    end

    def before_render(canvas)
      sync_value
    end

    def render(canvas)
      r = knob / 2.0
      @track_x = canvas.x + r
      @track_w = canvas.width - knob

      cy = (canvas.y + canvas.height / 2.0).round.to_f
      ty = (cy - track / 2.0).round.to_f
      kx = x_at(@index).round.to_f
      ga = grab_anim(@sliding ? 1 : 0)
      ks = knob + 4.0 * ga
      lift = sumi_theme.shape_lift * (1.0 - 0.5 * ga)
      bw = sumi_theme.shape_border

      bg, bc, fc = background, border_color, fill
      kc, kb, sh = knob_color, knob_border, sumi_theme.shadow
      tx, tw, tk = canvas.x, canvas.width, track

      draw do
        sumi_bordered(tx, ty, tw, tk) do |c|
          c.radius = 999.0
          c.color = bg
          c.border_color = bc
          c.border_width = bw
        end

        sumi_pill(tx, ty, kx - tx, tk) { |c| c.color = fc } if kx > tx

        sumi_pill(kx - ks / 2.0, cy - ks / 2.0 + lift, ks, ks) { |c| c.color = sh }

        sumi_bordered(kx - ks / 2.0, cy - ks / 2.0, ks, ks) do |c|
          c.radius = 999.0
          c.color = kc
          c.border_color = kb
          c.border_width = bw
        end
      end

      yield canvas
    end
  end
end