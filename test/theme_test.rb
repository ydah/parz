# frozen_string_literal: true

require "test_helper"

class ThemeTest < Minitest::Test
  # WCAG 2 thresholds: 4.5:1 for text, 3:1 for borders.
  Parz::Theme::ROLES.each do |name, role|
    define_method("test_contrast_of_#{name || "plain"}") do
      assert_operator contrast(role.text, role.fill), :>=, 4.5
      assert_operator contrast(role.stroke, Parz::Theme::BACKGROUND), :>=, 3
    end
  end

  def test_only_the_theme_contains_colors
    files = Dir[File.expand_path("../lib/**/*.rb", __dir__)].reject { it.end_with?("/theme.rb") }
    assert_empty(files.select { File.read(it, encoding: "UTF-8").match?(/"#\h{6}"/) })
  end

  private

  def contrast(a, b)
    light, dark = [luminance(a), luminance(b)].minmax.reverse
    (light + 0.05) / (dark + 0.05)
  end

  def luminance(color)
    red, green, blue = color.scan(/\h\h/).map do |hex|
      value = hex.to_i(16) / 255.0
      value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055)**2.4
    end
    (0.2126 * red) + (0.7152 * green) + (0.0722 * blue)
  end
end
