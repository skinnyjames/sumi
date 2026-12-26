module Sumi
  class FormItem
    attr_accessor :error, :disabled

    def initialize(on_blur: nil, on_change: nil)
      @error = nil
      @disabled = false
      @on_blur = on_blur
      @on_change = on_change
    end

    def error? = !@error.nil?

    def blur(value) = @on_blur&.call(value)
    def change(value) = @on_change&.call(value)
    def commit(value) = @on_blur&.call(value)
    def select(value) = commit(value)
  end
end
