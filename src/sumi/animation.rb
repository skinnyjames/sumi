module Sumi
  # Public: Easing functions that take a float between 0 and 1 (time passed) and returns a float between 0 and 1 (motion)
  #         Note: (out_back overshoots)
  module Ease
    class << self
      # constant motion
      def linear(t)       = t
      # start fast and slow at end
      def out_quad(t)     = 1 - (1 - t) * (1 - t)
      def out_cubic(t)    = 1 - (1 - t) ** 3
      # slow -> fast -> slow
      def in_out_cubic(t) = t < 0.5 ? 4 * t ** 3 : 1 - ((-2 * t + 2) ** 3) / 2
      # start fast then a long settle
      def out_expo(t)     = t >= 1 ? 1.0 : 1 - 2 ** (-10 * t)
      # fast past the limit and spring back
      def out_back(t)
        c1 = 1.70158
        c3 = c1 + 1
        1 + c3 * (t - 1) ** 3 + c1 * (t - 1) ** 2
      end
    end
  end

  module Animated
    class << self
      def clamp(v, lo = 0.0, hi = 1.0) = v < lo ? lo : (v > hi ? hi : v)
      def lerp(a, b, t) = a + (b - a) * t
      def lerp_rgb(a, b, t) = [0, 1, 2].map { |i| lerp(a[i], b[i], t).round }
      def lerp_color(a, b, t)
        Hokusai::Color.new(
          lerp(a.r, b.r, t).round,
          lerp(a.g, b.g, t).round,
          lerp(a.b, b.b, t).round,
          lerp(a.a, b.a, t).round
        )
      end

      def included(base)
        base.extend(ClassMethods)
      end
    end

    module ClassMethods
      def animations
        @animations ||= {}
      end

      # animate :knob, duration: 0.22, ease: :out_back
      # defines #knob(target) -> current eased value
      def animate(name, duration: 0.15, ease: :out_cubic)
        animations[name] = [duration, ease]

        define_method(name) do |target|
          tween(name, target).to(target).update
        end
      end
    end

    # Direct access, for one-shots like a ripple: tween(:ripple).from(0, 1)
    def tween(name, initial = 0.0)
      @tweens ||= {}
      @tweens[name] ||= begin
        duration, ease = self.class.animations[name] || [0.15, :out_cubic]
        Tween.new(initial, duration: duration, ease: ease)
      end
    end

    def animating?
      return false unless @tweens

      @tweens.each do |_name, tween| 
        return true unless tween.done? 
      end

      false
    end
  end

  class Tween
    attr_reader :value

    def initialize(value = 0.0, duration: 0.15, ease: :out_cubic)
      @value = @from = @to = value.to_f
      @duration = duration
      @ease = ease
      @timer = nil
    end

    # Public: Head toward target
    #
    # target - a float
    #
    # Returns self
    def to(target)
      target = target.to_f
      return self if target == @to

      @from = @value
      @to = target
      @timer = Hokusai::Util::Timer.new

      self
    end

    # Public: Play tween from start to target
    #
    # start - an initial value
    # target - the target value
    #
    # Returns self
    def from(start, target)
      @value = @from = start.to_f
      @to = target.to_f
      @timer = Hokusai::Util::Timer.new

      self
    end

    # Public: Updates animation
    #
    # Returns current value being animated
    def update
      return @value if done?

      time = Animated.clamp((Hokusai.monotonic - @timer.start) / @duration)
      @value = Animated.lerp(@from, @to, Ease.send(@ease, time))
      if time >= 1.0
        @value = @to
        @timer = nil
      end

      @value
    end

    def done? = @timer.nil?
  end
end