class ButtonSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::Button) do
          id "button"

          prop(:content) { "Hello" }

          on :click do |event|
            @counter += 1
          end
        end
      end

      attr_reader :counter

      def initialize(**args)
        @counter = 0

        super
      end
    end
  end

  test "click only emits once" do
    with_app(klass) do |client, app|
      client.block("#button").click

      expect(app.counter).to eql(1)
    end
  end
end
