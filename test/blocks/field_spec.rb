class FieldSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::Field) do
          id "field"
          prop(:label_text) { @label }
          prop(:helper) { @helper }
          prop(:error) { @error }
          prop(:rule) { @rule }

          child(Sumi::TextField) do
            id "textfield"
          end
        end
      end

      attr_accessor :label, :helper, :error, :rule

      def initialize(**args)
        @label = "Fruit"
        @helper = "Your favorite"
        @error = nil
        @rule = ->(val) do
          "Wrong fruit!" if val == "apples"
        end

        super
      end
    end
  end

  test "Field validates" do
    with_app(klass) do |client, app|
      expect(client.block("#field .feedback").prop("content")).to eql("Your favorite")

      client.block("#textfield") do |block|
        block.mousedown
        block.send_keys(["apples"])
      end

      # blur the input
      client.block("#field .label").click

      expect(client.block("#field .feedback").prop("content")).to eql("Wrong fruit!")
    end
  end

  test "Field helper text is optional" do
    with_app(klass) do |client, app|
      expect(client.block("#field .feedback").prop("content")).to eql("Your favorite")
      app.helper = nil
      expect(client.block("#field .feedback").prop("content")).to eql("")
    end
  end

  test "Field error overrides helper" do
    with_app(klass) do |client, app|
      expect(client.block("#field .feedback").prop("content")).to eql("Your favorite")
      app.error = "Whoa"
      expect(client.block("#field .feedback").prop("content")).to eql("Whoa")
    end
  end
end