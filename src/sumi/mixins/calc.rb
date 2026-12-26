module Sumi
  module Calc
    # Public: minimum of A and B
    # 
    # a - a number
    # b - a number
    # 
    # Returns the smaller number
    def min(a, b) = a < b ? a : b

    # Public: maximum of A and B
    # 
    # a - a number
    # b - a number
    # 
    # Returns the bigger number
    def max(a, b) = a > b ? a : b

    # Public: value clamped between min and max
    # 
    # value - a number
    # min - a number
    # max - a number
    # 
    # Returns min if value is less than it, max if value is greater, and value if neither
    def clamp(value, min, max) = (value < min ? min : (value > max ? max : value))
  end
end