module Sumi
  module Themed
    module InstanceMethods
      def sumi_theme
        theme ? theme : Sumi.theme
      end
    end

    def self.extended(klass)
      klass.include(InstanceMethods)
      klass.include(Render)
      klass.include(Calc)
      klass.include(Animated)
    end

    def themed(name, key, convert: nil)
      computed name, default: nil

      alias_method :"#{name}_prop", name

      define_method(name) do
        value = send(:"#{name}_prop")
        return sumi_theme.send(key).dup if value.nil?

        if convert && convert.is_a?(Proc)
          convert.call(value)
        elsif convert
          convert.send(:convert, value)
        else
          value
        end
      end
    end
  end
end
