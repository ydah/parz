# frozen_string_literal: true

require "test_helper"

# Renders test/figures/ and compares the result with the SVG files saved in test/golden/.
class GoldenTest < Minitest::Test
  # A state machine of this size cannot fit the width of an article.
  EXPECTED_WARNINGS = { "tcp-states" => [:too_wide] }.freeze

  Dir[File.join(__dir__, "figures/*.rb")].each do |path|
    define_method("test_#{File.basename(path, ".rb")}") do
      result = Parz.read(path)
      assert_empty result.errors.map(&:report)
      result.figures.each { compare(it) }
    end
  end

  private

  def compare(figure)
    warnings = Parz::Lint.call(Parz::Layout.call(figure))
    assert_equal EXPECTED_WARNINGS.fetch(figure.id, []), warnings.map(&:code),
                 "#{figure.id}: #{warnings.map(&:message)}"
    svg = Parz.render(figure)
    path = File.join(__dir__, "golden/#{figure.id}.svg")
    File.write(path, svg) if ENV["UPDATE_GOLDEN"]
    assert_path_exists path
    assert_equal File.read(path, encoding: "UTF-8"), svg, "#{figure.id} looks different"
  end
end
