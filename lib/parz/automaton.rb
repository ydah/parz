# frozen_string_literal: true

module Parz
  State = Data.define(:name, :label, :start, :accept)

  # The symbols on: accepts, and how they are shown.
  EDGE_SYMBOLS = { eps: "ε", any: "any", else: "other" }.freeze

  Edge = Data.define(:from, :to, :on, :label) do
    # How on: is shown when the author gives no label.
    def self.describe(on)
      case on
      when Symbol then EDGE_SYMBOLS.fetch(on)
      when Range then [on.begin, last(on)].uniq.map { Cell.visible(it) }.join("-")
      when Regexp then on.source
      when ::Array then on.map { describe(it) }.join(", ")
      else Cell.visible(on)
      end
    end

    def self.last(range) = range.exclude_end? ? (range.end.ord - 1).chr(Encoding::UTF_8) : range.end
    private_class_method :last

    def self.valid?(on)
      case on
      when Symbol then EDGE_SYMBOLS.key?(on)
      when Range then [on.begin, on.end].all? { it.is_a?(String) && it.length == 1 } && on.cover?(on.begin)
      when ::Array then on.any? && on.all? { !it.is_a?(Symbol) && valid?(it) }
      when String then !on.empty?
      else on.is_a?(Regexp) || on.is_a?(Integer)
      end
    end

    def eps? = on == :eps
    def else? = on == :else

    def hit?(item, on = self.on)
      case on
      when :any then true
      when Symbol then false
      when Range then item.length == 1 && on.cover?(item)
      when Regexp then item.match?(on)
      when ::Array then on.any? { hit?(item, it) }
      else on.to_s == item
      end
    end
  end

  # Works as an NFA: the current position is a set of states, kept in the order they were declared.
  Automaton = Data.define(:states, :edges) do
    def initialize(states:, edges:)
      @by_name = states.to_h { [it.name, it] }.freeze
      @outgoing = edges.group_by(&:from).transform_values!(&:freeze)
      @outgoing.default = [].freeze
      @outgoing.freeze
      super
    end

    attr_reader :by_name

    def start = closure(states.select(&:start))
    def find(name) = by_name[name]
    def outgoing(state) = @outgoing[state.name]

    # The transitions taken from the current states on one input item.
    def moves(current, item)
      current.flat_map do |state|
        own = outgoing(state)
        hits = own.select { it.hit?(item) }
        hits.empty? ? own.select(&:else?) : hits
      end
    end

    # The set of states after each item. It stops early when no transition applies.
    def walk(items)
      items.each_with_object([start]) do |item, sets|
        edges = moves(sets.last, item)
        break sets if edges.empty?

        sets << closure(edges.map { |edge| find(edge.to) })
      end
    end

    private

    def closure(from)
      reached = from.uniq
      reached.each do |state|
        outgoing(state).each do |edge|
          next unless edge.eps?

          target = find(edge.to)
          reached << target unless reached.include?(target)
        end
      end
      reached.one? ? reached : states & reached
    end
  end
end
