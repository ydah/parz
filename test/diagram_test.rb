# frozen_string_literal: true

require "test_helper"

class DiagramTest < Minitest::Test
  [[4, 6], [6, 10], [8, 14], [12, 21]].each do |states, edges|
    define_method("test_#{states}_states_#{edges}_edges") do
      50.times do |seed|
        layout = layout(random_automaton(Random.new(seed), states, edges))
        refute_includes layout.problems, :overlap, "seed=#{seed}"
        assert_empty crossing(layout), "seed=#{seed}"
      end
    end
  end

  def test_a_state_the_start_does_not_reach_goes_to_the_right
    layout = layout(automaton do
      state :a, start: true
      state :lost
      state :b
      edge :a, :b, on: "x"
      edge :lost, :a, on: "y"
    end)
    assert_equal(%i[a b lost], layout.nodes.sort_by(&:x).map { it.state.name })
  end

  def test_transitions_between_the_same_states_share_one_arrow
    layout = layout(automaton do
      state :a, start: true
      state :b
      edge :a, :b, on: "x"
      edge :a, :b, on: "0".."9"
    end)
    assert_equal ["x, 0-9"], texts(layout) - %w[a b]
    assert_equal 1, layout.paths.size
  end

  def test_circles_and_rounded_rectangles_are_never_mixed
    short = layout(automaton { state(:a, start: true) || state(:bcd) })
    long = layout(automaton { state(:a, start: true) || state(:abcd) })
    assert_equal [46, 46], short.nodes.map(&:w)
    assert_equal [60, 63], long.nodes.map(&:w)
  end

  def test_labels_stay_apart_even_when_long_or_dense
    wide = "\u{72B6}\u{614B}"
    layouts = [
      automaton do
        state :a, label: wide * 12, start: true
        state :b, label: "a very long state name"
        edge :a, :b, on: wide * 20
        edge :b, :a, on: "a long label for the way back"
        edge :b, :b, on: wide * 10
      end,
      automaton do
        8.times { |i| state i, start: i.zero? }
        8.times { |i| 8.times { |j| edge i, j, on: (i * j).to_s } }
      end
    ].map { layout(it) }
    layouts.each { refute_includes it.problems, :overlap }
  end

  def test_the_nearest_arrow_of_a_label_is_its_own
    layout = layout(automaton do
      state :retrying, start: true
      %i[connected active failed].each { state it }
      edge :retrying, :connected, on: "ok"
      edge :connected, :retrying, on: "reset"
      edge :retrying, :active, on: "resume"
      edge :active, :retrying, on: "connection lost"
      edge :retrying, :failed, on: "give up"
      edge :connected, :active, on: "login"
    end)
    texts = layout.call.shapes.grep(Parz::Text).to_h { [it.text, it] }
    origin = layout.call.shapes.grep(Parz::Rect).find { it.h == 46 }.then { |r| [r.x, r.y] }
    node = layout.nodes.first
    dx = origin[0] - node.left
    dy = origin[1] - node.top
    layout.paths.each do |path|
      left, top, right, bottom = texts.fetch(path[:edge][:label]).move(-dx, -dy).bounds
      near = layout.paths.min_by do |other|
        other[:pts].map { |x, y| Math.hypot([left - x, 0, x - right].max, [top - y, 0, y - bottom].max) }.min
      end
      assert_equal path[:edge], near[:edge]
    end
  end

  def test_arrows_go_around_states_wider_than_their_neighbors
    names = %i[a authenticated1 connecting_now b authenticated2 c d reconnecting_now e]
    fan = automaton do
      state :s, start: true
      names.each { state(it) || edge(:s, it, on: "x") }
    end
    skip = automaton do
      state :s, start: true
      %i[a a_very_long_name_in_the_middle_of_the_column b].each { state(it) || edge(:s, it, on: "x") }
      edge :a, :b, on: "skip"
    end
    [fan, skip].each { assert_empty crossing(layout(it)) }
  end

  def test_check_warns_when_a_label_could_belong_to_two_arrows
    crowded = automaton do
      state :hub, start: true
      6.times { state it }
      6.times { edge(:hub, it, on: "request#{it}") || edge(it, :hub, on: "done") }
    end
    assert_includes Parz::Lint.call(layout(crowded).call).map(&:code), :unclear_label
  end

  private

  def automaton(&) = Parz::Dsl::AutomatonScope.build(&)

  def layout(automaton)
    Parz::Layout::Diagram.new(Parz::Part::Diagram.new(automaton, [], [], nil, nil)).tap(&:call)
  end

  def texts(layout) = layout.call.shapes.grep(Parz::Text).map(&:text)

  # Every state can be reached from an earlier one, and the other transitions are random.
  def random_automaton(rng, count, edges)
    names = Array.new(count) { :"q#{it}" }
    pairs = (1...count).map { |i| [names[rng.rand([i - 3, 0].max...i)], names[i]] }
    pairs = (pairs << [names.sample(random: rng), names.sample(random: rng)]).uniq while pairs.size < edges
    states = names.each_with_index.map { |n, i| Parz::State.new(n, n.to_s, i.zero?, i == count - 1) }
    Parz::Automaton.new(states, pairs.map do |from, to|
      Parz::Edge.new(from, to, "x", ("a".."z").to_a.sample(rng.rand(1..3), random: rng).join)
    end)
  end

  # Arrows that pass over a state that is not one of their ends.
  def crossing(layout)
    boxes = layout.nodes.to_h { [it.state.name, it.bounds] }
    layout.paths.select do |path|
      others = boxes.except(*path[:edge].values_at(:from, :to)).values
      path[:pts].any? { |x, y| others.any? { |box| inside?(box, x, y) } }
    end
  end

  def inside?((left, top, right, bottom), x, y) = x.between?(left, right) && y.between?(top, bottom)
end
