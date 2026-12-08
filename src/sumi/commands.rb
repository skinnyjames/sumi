module Sumi
  module Commands
    DoubleRect = Struct.new(:radius, :color, :border_color, :border_width, :alpha)
    Rect = Struct.new(:radius, :color, :alpha)
    Text = Struct.new(:size, :color, :alpha) do
      attr_accessor :font
    end
  end
end
