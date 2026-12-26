# frozen_string_literal: true

module Parz
  module Layout
    class Diagram
      # Decides the column of each state and the order inside each column.
      class Columns
        PASSES = 4

        # The [column, row] of each state.
        def self.spots(columns)
          columns.each_with_index.flat_map do |names, column|
            names.each_with_index.map { |name, row| [name, [column, row]] }
          end.to_h
        end

        # links are pairs of state names.
        def initialize(automaton, links)
          @automaton = automaton
          @links = links
        end

        def call
          ranks = self.ranks
          columns = @automaton.states.map(&:name).group_by { ranks[it] }.sort.map(&:last)
          near = @links.select { |from, to| (ranks[from] - ranks[to]).abs == 1 }
          neighbors = near.flat_map { |a, b| [[a, b], [b, a]] }.group_by(&:first).transform_values { it.map(&:last) }
          tries = (1..PASSES).inject([columns]) { |acc, _| acc << sweep(acc.last, neighbors) }
          tries.min_by.with_index { |order, i| [crossings(order, near, ranks), i] }
        end

        private

        # The shortest distance from the start. States it does not reach get a column of their own at the right.
        def ranks
          found = { @automaton.states.find(&:start).name => 0 }
          targets = @links.group_by(&:first).transform_values { it.map(&:last) }
          queue = found.keys
          queue.each do |name|
            targets.fetch(name, []).each do |to|
              next if found.key?(to)

              found[to] = found[name] + 1
              queue << to
            end
          end
          unreached = found.values.max + 1
          @automaton.states.to_h { [it.name, found.fetch(it.name, unreached)] }
        end

        # Sorts each column by the mean position of the neighbors in the columns next to it.
        def sweep(columns, neighbors)
          places = places(columns)
          columns.map do |names|
            sorted = names.sort_by.with_index do |name, i|
              around = neighbors.fetch(name, [name])
              [around.sum { places[it] } / around.size, i]
            end
            sorted.each_with_index { |name, i| places[name] = i - ((names.size - 1) / 2.0) }
          end
        end

        def places(columns)
          columns.flat_map { |names| names.each_with_index.map { |name, i| [name, i - ((names.size - 1) / 2.0)] } }.to_h
        end

        def crossings(columns, near, ranks)
          places = places(columns)
          lines = near.map { |pair| pair.sort_by { ranks[it] } }.uniq.group_by { |left, _| ranks[left] }
          lines.values.sum do |same|
            same.combination(2).count do |(a, b), (c, d)|
              ((places[a] - places[c]) * (places[b] - places[d])).negative?
            end
          end
        end
      end
    end
  end
end
