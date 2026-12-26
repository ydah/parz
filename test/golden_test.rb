# frozen_string_literal: true

require "test_helper"

# Renders test/figures/ and compares the result with the SVG files saved in test/golden/.
class GoldenTest < Minitest::Test
  Dir[File.join(__dir__, "figures/*.rb")].each do |path|
    define_method("test_#{File.basename(path, ".rb")}") do
      result = Parz.read(path)
      assert_empty result.errors.map(&:report)
      result.figures.each { compare(it) }
    end
  end

  private

  def compare(figure)
    assert_empty Parz::Lint.call(Parz::Layout.call(figure)), figure.id
    svg = Parz.render(figure)
    path = File.join(__dir__, "golden/#{figure.id}.svg")
    File.write(path, svg) if ENV["UPDATE_GOLDEN"]
    assert_path_exists path
    assert_equal File.read(path, encoding: "UTF-8"), svg, "#{figure.id} looks different"
  end
end
