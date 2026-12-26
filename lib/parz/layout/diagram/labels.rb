# frozen_string_literal: true

module Parz
  module Layout
    class Diagram
      LABEL_HEIGHT = 16

      # A placed label. behind tells whether an arrow runs under it,
      # and problem is :overlap, :unclear when another arrow is as close as its own, or nil.
      Label = Data.define(:route, :x, :y, :behind, :problem) do
        def self.width(text) = TextWidth.of(text, Theme::EDGE) + 6

        def w = Label.width(route.link.label)
        def bounds = Label.box(x, y, w)

        def self.box(x, y, w) = [x - (w / 2.0), y - (LABEL_HEIGHT / 2.0), x + (w / 2.0), y + (LABEL_HEIGHT / 2.0)]
      end

      # Puts the label of every arrow where it touches no state, no other label, and no other arrow.
      class Labels
        GAP = 5
        APART = 8
        # Farther from other arrows than GAP, so that the nearest arrow is the label's own.
        CLEAR = 6
        # Half the size of the square around the tip of an arrow that stays visible.
        TIP = 6
        FRACTIONS = [0.5, 0.42, 0.58, 0.34, 0.66, 0.26, 0.74, 0.18, 0.82].freeze
        ORDER = { loop: 0, beside: 1, on: 2 }.freeze

        def initialize(nodes, routes)
          @solid = nodes.map { Geometry.grow(it.bounds, 2) } + routes.map { Geometry.grow([*it.tip, *it.tip], TIP) }
          @lines = routes.map { [it, it.points, it.bounds] }
          @routes = routes
          @placed = []
        end

        def call
          @routes.sort_by.with_index { |route, i| [ORDER.fetch(route.place), i] }.each { place(it) }
          @placed
        end

        private

        def place(route)
          w = Label.width(route.link.label)
          tries = candidates(route, w)
          open = tries.reject { |x, y| covers?(Label.box(x, y, w)) }
          clear = open.lazy.select { |x, y, on| clear?(route, Label.box(x, y, w), on) }
          best = clear.find { |x, y| apart?(Label.box(x, y, w)) } || clear.first
          problem = open.empty? ? :overlap : :unclear unless best
          x, y = best || open.first || tries.first
          @placed << Label.new(route, x, y, crossing(Label.box(x, y, w)).any?, problem)
        end

        # Whether a label would hide a state, an arrowhead, or another label.
        def covers?(box)
          @solid.any? { Geometry.overlap?(box, it) } || @placed.any? { Geometry.overlap?(box, it.bounds) }
        end

        # A label on its own arrow belongs to it at a glance. One beside it has to keep away from the others.
        def clear?(route, box, on)
          return (crossing(box) - [route]).empty? if on

          !Geometry.crosses?(route.points, box) && (crossing(Geometry.grow(box, CLEAR)) - [route]).empty?
        end

        # Labels side by side would read as one.
        def apart?(box) = @placed.none? { Geometry.overlap?(Geometry.grow(box, APART), it.bounds) }

        def crossing(box)
          @lines.filter_map do |route, points, bounds|
            route if touch?(bounds, box) && Geometry.crosses?(points, box)
          end
        end

        # Bounds of straight arrows have no area, so touching counts here.
        def touch?(a, b) = a[0] <= b[2] && b[0] <= a[2] && a[1] <= b[3] && b[1] <= a[3]

        # Centers to try, in order. The last item tells whether the label sits on its own arrow.
        def candidates(route, w)
          return around_loop(route, w) if route.place == :loop

          sides = route.place == :on ? [0, 1, -1] : [route.side, -route.side, 0]
          spots = FRACTIONS.map { route.place == :on ? Geometry.at(route.points, it) : Geometry.step(route.points, it) }
          sides.flat_map { |side| spots.map { |point, direction| offset(point, direction, side, w) } }
        end

        def offset((x, y), (dx, dy), side, w)
          return [x, y, true] if side.zero?

          distance = side * (GAP + reach(dy, -dx, w))
          [x + (dy * distance), y - (dx * distance), false]
        end

        # How far a label extends from its center along a unit vector.
        def reach(dx, dy, w) = (dx.abs * (w - 6) / 2.0) + (dy.abs * LABEL_HEIGHT / 2)

        def around_loop(route, w)
          cx, cy, ux, uy = route.side
          out = Theme::STATE_RADIUS + Router::LOOP_HEIGHT - (LABEL_HEIGHT / 2)
          [0, 8, 16].map { |extra| out + extra + reach(ux, uy, w) }.map { [cx + (ux * it), cy + (uy * it), false] } +
            [1, -1].map { |side| [cx + (ux * 42) - (uy * side * (24 + (w / 2.0))), cy + (uy * 42), false] }
        end
      end
    end
  end
end
