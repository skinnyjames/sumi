require_relative "../src/sumi"

module Sumi
  module Screenshots
    extend Theorem::Control::Reporter

    class << self
      attr_accessor :current
    end

    subscribe :test_started do |test|
      Screenshots.current = test
    end

    subscribe :suite_finished do |results, _duration|
      results.select(&:failed?).each do |result|
        file = result.test.notary.read("screenshot")
        puts "#{result.full_name}: #{file}" if file
      end
    end
  end

  module Harness
    include Theorem::Control::Harness

    load_tests do |options|
      Dir.glob("./test/**/*.rb") do |file|
        eval File.read(file) if file =~ /spec\.rb$/
      end

      Sumi::Hypothesis.registry
    end
  end
    
  module Hypothesis
    include Harness
    include Theorem::Control::Hypothesis
    include Theorem::StdoutReporter
    include Sumi::Screenshots
  end

  class Test
    include Hypothesis
    include Matchers
    include Hokusai::Automation::Testing

    # Save screenshot on failure
    def with_app(klass, **args, &block)
      super(klass, **args) do |client, app|
        begin
          block.call(client, app)
        rescue StandardError => ex
          test = Sumi::Screenshots.current
          name = test.full_name.gsub("::", "-").gsub(" ", "_").gsub("/", "-").gsub("'", "")
          file = "failure-#{name}.png"

          Hokusai.screenshot(file)
          test.notate { |note| note.write("screenshot", file) }
          raise ex
        end
      end
    end
  end
end

def get_block_by_type(block, type)
  return block if (block.node.ast.type == type) || (block.node.portal&.ast&.has_if_condition? && block.node.portal&.ast&.type == type)

  block.children.each do |child|
    if b = get_block_by_type(child, type)
      return b
    end
  end

  nil
end

def get_blocks_by_type(block, type, results = [])
  if block.node.ast.type == type
    results << block

    return
  end

  block.children.each do |child|
    get_blocks_by_type(child, type, results)
  end

  results
end

passed = Sumi::Hypothesis.run!.zero?

unless passed
  puts "\n"

  raise "Failed run"
end