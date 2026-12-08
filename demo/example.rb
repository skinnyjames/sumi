module Sumi
  module Flow
    def self.included(base)
      base.computed :justify, default: nil, convert: proc(&:to_sym)
      base.computed :align, default: nil, convert: proc(&:to_sym)
      base.computed :gap, default: 0.0, convert: proc(&:to_f)
    end

    def render(canvas)
      super(canvas) do |c|
        c.justify = justify
        c.align = align
        c.gap = gap
        yield c
      end
    end
  end

  class Row < Hokusai::Blocks::Hblock
    include Flow
  end

  class Column < Hokusai::Blocks::Vblock
    include Flow
  end
end


module Sumi
  class Switch < Hokusai::Block
    template <<~EOF
      [template]
        vblock { @click="toggle" cursor="pointer" }
    EOF

    uses(vblock: Hokusai::Blocks::Vblock)

    computed :on, default: false

    def initialize(**args)
      @t = nil
      super
    end

    def toggle(event) = emit("change", !on)

    def render(canvas)
      target = on ? 1.0 : 0.0
      @t ||= target
      @t += (target - @t) * 0.25          # ease toward target each frame
      @t = target if (target - @t).abs < 0.01

      w, h = 36.0, 20.0
      x = (canvas.x + canvas.width - w).round.to_f
      y = (canvas.y + (canvas.height - h) / 2).round.to_f
      knob = h - 6.0
      kx = x + 3.0 + (w - knob - 6.0) * @t

      off_c = [62, 65, 72]
      on_c  = [214, 170, 72]
      track = off_c.zip(on_c).map { |a, b| (a + (b - a) * @t).round }

      draw do
        rect(x, y, w, h) { |c| c.color = Hokusai::Color.new(*track); c.round = h / 2 }
        circle(kx + knob / 2, y + h / 2, knob / 2) { |c| c.color = Hokusai::Color.new(245, 245, 247) }
      end

      yield canvas
    end
  end

  class SettingRow < Hokusai::Block
    template <<~EOF
      [template]
        row { height="56" gap="16" align="center" background="38,40,44" }
          column { justify="center" gap="2" }
            label { :content="title" size="14" color="230,230,232" height="18" }
            label { :content="description" size="12" color="150,152,160" height="16" }
          switch { width="36" height="56" :on="on" @change="changed" }
    EOF

    uses(
      row: Sumi::Row,
      column: Sumi::Column,
      label: Hokusai::Blocks::Text,
      switch: Sumi::Switch
    )

    computed! :title
    computed :description, default: "hello"
    computed :on, default: false

    def changed(value) = emit("change", value)

    def before_render(canvas)
      canvas.inset(Hokusai::Padding.new(0, 16, 0, 16))
    end
  end
end

class LayoutDemo < Hokusai::Block
  style <<-EOF
  [style]
    setting { 
      title: "Snap to grid";
      description: "Align strokes to canvas grid";
    }
  EOF
  template <<~EOF
    [template]
      setting_row { ...setting height="56.0" :on="snap" @change="set_snap" }
      column { gap="12" background="24,24,28" }
        row { height="40" gap="8" justify="start" background="40,40,46" }
          box { width="60" height="24" background="127,119,221" }
          box { width="60" height="24" background="127,119,221" }
          box { width="60" height="24" background="127,119,221" }
        row { height="40" gap="8" justify="center" background="40,40,46" }
          box { width="60" height="24" background="127,119,221" }
          box { width="60" height="24" background="127,119,221" }
          box { width="60" height="24" background="127,119,221" }
        row { height="40" gap="8" justify="end" background="40,40,46" }
          box { width="60" height="24" background="127,119,221" }
          box { width="60" height="24" background="127,119,221" }
          box { width="60" height="24" background="127,119,221" }
        row { height="40" gap="8" justify="between" background="40,40,46" }
          box { width="60" height="24" background="127,119,221" }
          box { width="60" height="24" background="127,119,221" }
          box { width="60" height="24" background="127,119,221" }
        row { height="56" gap="8" align="center" background="40,40,46" }
          box { width="60" height="20" background="29,158,117" }
          box { width="60" height="20" background="29,158,117" }
          box { width="60" height="20" background="29,158,117" }
        row { height="56" gap="8" align="end" background="40,40,46" }
          box { width="60" height="20" background="29,158,117" }
          box { width="60" height="20" background="29,158,117" }
          box { width="60" height="20" background="29,158,117" }
        row { height="40" gap="8" background="40,40,46" }
          box { width="24" height="24" background="186,117,23" }
          box { background="60,60,68" }
          box { width="32" height="24" background="186,117,23" }
        column { width="200" height="120" gap="4" justify="center" align="center" background="40,40,46" }
          box { width="120" height="20" background="216,90,48" }
          box { width="80" height="20" background="216,90,48" }
        row { height="40" gap="8" background="40,40,46" }
          box { width="25%" height="24" background="83,74,183" }
          box { width="50%" height="24" background="127,119,221" }
        row { height="40" gap="8" justify="between" background="40,40,46" }
          box { width="20%" height="24" background="83,74,183" }
          box { width="20%" height="24" background="83,74,183" }
          box { width="20%" height="24" background="83,74,183" }
        row { height="40" background="40,40,46" }
          box { width="30%" height="24" background="29,158,117" }
          box { background="60,60,68" }
          box { width="10%" height="24" background="29,158,117" }
        column { height="25%" align="center" background="40,40,46" }
          box { width="50%" height="20" background="216,90,48" }
  EOF

  uses(
    column: Sumi::Column,
    row: Sumi::Row,
    box: Hokusai::Blocks::Vblock,
    setting_row: Sumi::SettingRow
  )

  attr_accessor :snap

  def snap
    @snap || false
  end

  def set_snap(val)
    @snap = val
  end
end

Hokusai::Backend.run(LayoutDemo) do |config|
  config.after_load do
    Hokusai.fonts.register "default", Hokusai::Backend::Font.default
    Hokusai.fonts.activate "default"
  end
end