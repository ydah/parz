# frozen_string_literal: true

require "test_helper"

class LintTest < Minitest::Test
  def test_a_readable_figure_has_no_warnings
    assert_empty codes(frame(0, 0, 80, 36), text(40, 18, "ok"))
  end

  def test_overlapping_text
    assert_equal [:overlap], codes(text(40, 18, "first"), text(50, 20, "second"))
  end

  def test_text_that_crosses_a_border
    assert_equal [:crosses_border], codes(frame(20, 0, 30, 36), text(45, 18, "long text"))
  end

  def test_a_filled_shape_hides_the_border_under_it
    label = Parz::Rect.new(x: 0, y: 5, w: 100, h: 26, fill: "#FFFFFF")
    assert_empty codes(frame(20, 0, 30, 36), label, text(45, 18, "long text"))
  end

  def test_text_outside_the_figure
    assert_equal [:outside], codes(text(195, 18, "outside"))
  end

  def test_a_wide_figure
    box = Parz::Box.new(961, 10, [])
    assert_equal [:too_wide], Parz::Lint.call(box).map(&:code)
  end

  def test_no_warning_for_a_badge_next_to_a_colored_cell
    figure = Parz::Dsl::FigureScope.parts("the figure") do
      table { header("a", "b") || row(removed("s3"), error("r1")) }
    end
    assert_empty Parz::Lint.call(Parz::Layout.call(Parz::Figure.new("x", "t", figure, 1)))
  end

  def test_no_text_runs_off_in_capitals
    assert_operator Parz::TextWidth.of("SHIFT NUM, THEN REDUCE BY FACTOR", Parz::Theme::HEADING), :>=, 14 * 32 * 0.671
  end

  private

  def codes(*shapes) = Parz::Lint.call(Parz::Box.new(200, 40, shapes)).map(&:code)
  def text(x, y, string) = Parz::Text.new(x:, y:, text: string, font: Parz::Theme::CELL)
  def frame(x, y, w, h) = Parz::Layout::Cells.frame(nil, x, y, w, h)
end
