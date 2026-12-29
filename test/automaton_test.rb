# frozen_string_literal: true

require "test_helper"

class AutomatonTest < Minitest::Test
  def test_edges_use_the_declared_state_names
    machine = automaton do
      state 1, start: true
      state 2, accept: true
      edge 1.0, 2.0, on: "x"
    end
    assert_equal [[1], [2]], walk(machine, ["x"])
    diagram = Parz::Part::Diagram.new(machine, [], [], nil, nil)
    assert_empty Parz::Lint.call(Parz::Layout.part(diagram, false))
  end

  def test_epsilon_cycles_and_fallback_edges_keep_declaration_order
    machine = automaton do
      state :s, start: true
      state :a
      state :b
      state :end
      edge :s, :b, on: :eps
      edge :b, :s, on: :eps
      edge :s, :end, on: :else
      edge :b, :a, on: "x"
      edge :b, :b, on: :else
    end
    assert_equal [%i[s b], %i[a end]], walk(machine, %w[x y])
    assert_equal [%i[s b], %i[s b end]], walk(machine, ["y"])
  end

  def test_a_range_matches_one_character_only
    digits = automaton do
      state :a, start: true
      state :b
      edge :a, :b, on: "0".."9"
    end
    assert_equal [%i[a], %i[b]], walk(digits, ["1"])
    assert_equal [%i[a]], walk(digits, ["10"])
  end

  def test_follows_epsilon_and_every_transition_on_the_same_input
    nfa = automaton do
      state :a, start: true
      state :b
      state :c
      state :d
      edge :a, :b, on: :eps
      edge :b, :b, on: "x"
      edge :b, :c, on: "x"
      edge :c, :a, on: :eps
      edge :c, :d, on: "y"
    end
    assert_equal [%i[a b], %i[a b c], %i[d]], walk(nfa, %w[x y])
  end

  def test_else_applies_only_when_no_other_transition_does
    string = automaton do
      state :in, start: true
      state :out
      edge :in, :in, on: :else
      edge :in, :out, on: '"'
    end
    assert_equal [%i[in], %i[in], %i[out]], walk(string, ["a", '"'])
  end

  def test_on_accepts_regexps_arrays_and_any
    mixed = automaton do
      state :a, start: true
      state :b
      state :c
      edge :a, :b, on: /[^"]/
      edge :b, :c, on: ["+", "0".."9"]
      edge :c, :a, on: :any
    end
    assert_equal [%i[a], %i[b], %i[c], %i[a]], walk(mixed, %w[z 7 anything])
    assert_equal ['[^"]', "+, 0-9", "any"], mixed.edges.map(&:label)
  end

  private

  def automaton(&) = Parz::Dsl::AutomatonScope.build(&)

  def walk(automaton, items) = automaton.walk(items).map { |set| set.map(&:name) }
end
