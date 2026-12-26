class TextFieldSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::TextField) do
          id "textfield"
          prop(:password) { @password }
          prop(:mask) { @mask }

          on :change do |val|
            @changed = val
          end

          on :submit do |val|
            @value = val
          end
        end
      end

      attr_accessor :changed, :value, :password, :mask

      def initialize(**args)
        @changed = nil
        @value = nil

        super
      end
    end
  end

  test "regular input" do
    with_app(klass) do |client, app|
      client.block("#sumi_editable") do |block|
        block.mousedown
        block.send_keys(["Hello World", :enter])
      end

      expect(app.changed).to eql("Hello World")
      expect(app.value).to eql("Hello World")
    end
  end

  test "keyboard nav" do
    with_app(klass) do |client, app|
      client.block("#sumi_editable") do |block|
        block.mousedown
        block.send_keys(["a", :left, "b", :right, "c", "def", :backspace])
      end

      expect(app.changed).to eql("bacde")
    end
  end

  test "password with mask" do
    with_app(klass) do |client, app|
      app.password = true
      app.mask = "+"
      client.block("#sumi_editable") do |block|
        block.mousedown
        block.send_keys(["password"])
      end

      expect(client.block("#textfield").invoke("display_text")).to eql("++++++++")
    end
  end
end