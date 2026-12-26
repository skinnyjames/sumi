class SliderSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::Slider) do
          id "slider"
          prop(:value) { @value }
          prop(:min) { @min }
          prop(:max) { @max }
          prop(:step) { @step }
          on(:change) {|value| @value = value}
        end
      end

      attr_accessor :value
      attr_accessor :min, :max, :step

      def initialize(**args)
        @min = 0
        @max = 100
        @step = 1
        @value = 0

        super
      end
    end
  end

  test "slider emits value by step" do
    with_app(klass, width: 100, height: 20) do |client, app|
      expect(app.value).to eql(0)
      client.block("#slider").drag_to(100.0, 10.0)
      expect(app.value).to eql(100.0)
      app.step = 20
      app.value = 0
      client.block("#slider").drag_to(45.0, 10.0)
      expect(app.value).to eql(40.0)
      app.value = 0
      client.block("#slider").drag_to(75.0, 10.0)
      expect(app.value).to eql(80.0)
    end
  end
end
