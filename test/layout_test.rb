# frozen_string_literal: true

require "test_helper"

class LayoutTest < Minitest::Test
  def test_a_deep_parse_tree_draws_every_node_and_link
    depth = 10_000
    parse = Parz::Dsl::ShiftReduceScope.build(["x"]) do
      shift
      reduce "E -> x"
      (depth - 1).times { reduce "E -> E" }
    end
    box = Parz::Layout::Tree.call(Parz::Part::Tree.new(parse.roots, nil))
    texts = box.shapes.grep(Parz::Text)
    assert_equal depth, box.shapes.grep(Parz::Path).size
    assert_equal(depth, texts.count { it.text == "E" })
    assert_equal "x", texts.last.text
    assert_operator texts.last.y, :>, texts.first.y
  end

  def test_an_empty_parse_stack_has_a_visible_caption
    box = Parz::Layout::Tree.call(Parz::Part::Tree.new([], nil))
    assert_equal ["empty"], box.shapes.grep(Parz::Text).map(&:text)
  end

  def test_a_trace_wraps_the_item_with_no_transition_and_stops_there
    machine = Parz::Dsl::AutomatonScope.build do
      state :a, start: true
      edge :a, :a, on: "x"
    end
    cells = Parz::Cell.list(%w[x x x x x unexpected-long-token unused])
    box = Parz::Layout::RunTrace.call(Parz::Part::Run.new(machine, cells, nil))
    labels = box.shapes.grep(Parz::Text).group_by(&:text)

    assert_operator box.w, :<=, Parz::Theme::MAX_WIDTH - (2 * Parz::Theme::MARGIN)
    token = labels.fetch("unexpected-long-token").first
    assert_operator token.y, :>, labels.fetch("x").last.y
    assert_equal token.y, labels.fetch("no transition").first.y
    refute labels.key?("unused")
  end

  def test_the_same_part_stays_at_the_same_x_in_every_step
    figure = Parz.read(File.join(__dir__, "figures/data.rb")).figures.find { it.id == "shift-steps" }
    cells = Parz::Layout.call(figure).shapes.grep(Parz::Rect).select { [it.w, it.h] == [36, 36] }
    rows = cells.group_by(&:y).values.map { |row| row.map(&:x).sort }
    assert_equal 2, rows.size
    assert_equal rows.first, rows.last
  end
end
