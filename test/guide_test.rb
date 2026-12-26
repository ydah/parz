# frozen_string_literal: true

require "test_helper"
require "tempfile"

# Runs every example in the guide, so that the guide cannot fall behind the DSL.
class GuideTest < Minitest::Test
  GUIDE = File.expand_path("../lib/parz/guide.md", __dir__)

  File.read(GUIDE, encoding: "UTF-8").scan(/^```ruby\n(.*?)^```/m).flatten.each_with_index do |source, i|
    define_method("test_example_#{i + 1}") do
      Tempfile.create(["guide", ".rb"]) do |f|
        f.write(source)
        f.close
        result = Parz.read(f.path)
        assert_empty result.errors.map(&:report)
        result.figures.each { assert_empty Parz::Lint.call(Parz::Layout.call(it)), it.id }
      end
    end
  end
end
