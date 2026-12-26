# frozen_string_literal: true

require "test_helper"

class LayoutTest < Minitest::Test
  def test_the_same_part_stays_at_the_same_x_in_every_step
    figure = Parz.read(File.join(__dir__, "figures/data.rb")).figures.find { it.id == "shift-steps" }
    cells = Parz::Layout.call(figure).shapes.grep(Parz::Rect).select { [it.w, it.h] == [36, 36] }
    rows = cells.group_by(&:y).values.map { |row| row.map(&:x).sort }
    assert_equal 2, rows.size
    assert_equal rows.first, rows.last
  end
end
