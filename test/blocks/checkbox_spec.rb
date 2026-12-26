class CheckboxSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::Checkbox) do
          id "checkbox"

          on :change do |value|
            @checked = value
          end
        end
      end

      attr_reader :checked

      def initialize(**args)
        @checked = false
        super
      end
    end
  end

  test "uncontrolled checkbox emits checked events" do
    with_app(klass) do |client, app|
      checkbox = client.block("#checkbox")
      expect(app.checked).to be(false)
      checkbox.click
      expect(app.checked).to be(true)
      checkbox.click
      expect(app.checked).to be(false)
    end
  end

  let(:managed) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::Checkbox) do
          id "checkbox-managed"

          prop :checked do
            @checked
          end

          on :change do |value|
            @checked = value
          end
        end
      end

      attr_accessor :checked

      def initialize(**args)
        @checked = true
        super
      end
    end
  end

  test "checkbox can be controlled" do
    with_app(managed) do |client, app|
      checkbox = client.block("#checkbox-managed")
      expect(app.checked).to be(true), "init true"
      checkbox.click
      expect(app.checked).to be(false), "click false"
      checkbox.click
      expect(app.checked).to be(true), "click true"
      app.checked = false
      checkbox.click
      expect(app.checked).to be(true), "failed to sync managed check"
    end
  end
end