class SwitchSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::Switch) do
          id "switch"

          prop(:value) { @value }
          on(:change) { |value| @value = value }
        end
      end

      attr_accessor :value

      def initialize(**args)
        @value = true
        super
      end
    end
  end

  test "switch can be controlled" do
    with_app(klass) do |client, app|
      switch = client.block("#switch")
      expect(app.value).to be(true), "init true"
      switch.click
      expect(app.value).to be(false), "click false"
      switch.click
      expect(app.value).to be(true), "click true"
      app.value = false
      switch.click
      expect(app.value).to be(true), "failed to sync managed switch"
    end
  end
end