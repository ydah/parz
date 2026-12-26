# frozen_string_literal: true

module Parz
  module Layout
    class Diagram
      LABEL_HEIGHT = 16

      # A placed label. behind tells whether an arrow runs under it.
      Label = Data.define(:route, :x, :y, :behind) do
        def self.width(text) = TextWidth.of(text, Theme::EDGE.size) + 6

        def w = Label.width(route.link.label)
        def bounds = Label.box(x, y, w)

        def self.box(x, y, w) = [x - (w / 2.0), y - (LABEL_HEIGHT / 2.0), x + (w / 2.0), y + (LABEL_HEIGHT / 2.0)]
      end

      # Puts the label of every arrow where it touches no state, no other label, and no other arrow.
      class Labels
        GAP = 5
        APART = 8
        FRACTIONS = [0.5, 0.42, 0.58, 0.34, 0.66, 0.26, 0.74, 0.18, 0.82].freeze
        ORDER = { loop: 0, beside: 1, on: 2 }.freeze

        attr_reader :warnings

        def initialize(nodes, routes)
          @nodes = nodes.map { [it.state.label, Geometry.grow(it.bounds, 2)] }
          @lines = routes.map { [it, it.points, it.bounds] }
          @routes = routes
          @placed = []
          @warnings = []
        end

        def call
          @routes.sort_by.with_index { |route, i| [ORDER.fetch(route.place), i] }.each { place(it) }
          @placed
        end

        private

        def place(route)
          w = Label.width(route.link.label)
          tries = candidates(route, w)
          open = tries.reject { |x, y| solid(Label.box(x, y, w)) }
          free = open.select { |x, y, on| free?(route, Label.box(x, y, w), on) }
          x, y = free.find { |x, y| apart?(Label.box(x, y, w)) } || free.first || open.first || tries.first
          box = Label.box(x, y, w)
          warn(route, box) if open.empty?
          @placed << Label.new(route, x, y, crossing(box).any?)
        end

        def warn(route, box) = @warnings << "#{route.link.label} overlaps #{solid(box)}"

        # What a label must never cover: a state or another label.
        def solid(box)
          @nodes.each { |name, other| return name if Geometry.overlap?(box, other) }
          @placed.each { return it.route.link.label if Geometry.overlap?(box, it.bounds) }
          nil
        end

        def free?(route, box, on) = (crossing(box) - (on ? [route] : [])).empty?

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
