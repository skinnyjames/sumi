class TextAreaSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::TextArea) do
          id "textarea"

          on :change do |val|
            @changed = val
          end
        end
      end

      attr_accessor :changed

      def initialize(**args)
        @changed = nil

        super
      end
    end
  end

  test "regular input" do
    with_app(klass) do |client, app|
      client.block("#sumi_editable") do |block|
        block.mousedown
        block.send_keys(["Hello World", :enter, "Hi"])
      end

      expect(app.changed).to eql("Hello World\nHi")
    end
  end

  test "keyboard nav" do
    with_app(klass) do |client, app|
      client.block("#sumi_editable") do |block|
        block.mousedown
        block.send_keys(["a", :left, "b", :right, "c", "def", :enter, "23", :enter, "abc"])
      end

      expect(app.changed).to eql("bacdef\n23\nabc")
    end
  end
end