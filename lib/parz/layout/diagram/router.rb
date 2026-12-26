# frozen_string_literal: true

module Parz
  module Layout
    class Diagram
      # An arrow. ops is the path up to the tip, and points the same path as a polyline.
      # place tells Labels where to try first: :beside, :on, or :loop. side is the preferred side of the path.
      Route = Data.define(:link, :ops, :points, :place, :side) do
        def self.build(link, ops, place, side) = new(link, ops, Geometry.flatten(ops), place, side)

        def tip = points.last
        def direction = Geometry.unit(points[-2], points[-1])
        def bounds = Geometry.bounds(points)
      end

      # Decides the path of every arrow.
      class Router
        BULGE = 26
        ARC_STEP = 22
        ARC_UPWARD = 18
        ARC_SCALES = [1, 1.25, 1.5, 2, 2.5].freeze
        LANE = 30
        LANE_STEP = 26
        LOOP_HEIGHT = 40
        LOOP_ANGLES = [-90, 90, -45, 45, -135, 135].freeze
        CORNER = 12
        CLEARANCE = 4

        # How far an arc to a state that many rows away swells.
        def self.arc_bulge(rows, upward) = BULGE + (ARC_STEP * rows) + (upward ? ARC_UPWARD : 0)

        # columns is the names of the states in each column, and nodes maps a name to its Node.
        def initialize(columns, nodes, links)
          @nodes = nodes
          @links = links
          @pairs = links.to_h { [[it.from, it.to], true] }
          @spots = Columns.spots(columns)
          @sizes = columns.map(&:size)
          @edges = columns.map { |names| names.map { nodes[it].half }.max }
        end

        def call
          loops, others = @links.partition { it.from == it.to }
          backs, shorts = others.partition { back?(it) }
          routes = shorts.map { short(it) }
          placed = routes + lanes(backs, [])
          loops = loops.map { self_loop(it, placed) }
          loops + routes + lanes(backs, loops)
        end

        private

        def column(name) = @spots[name][0]
        def row(name) = @spots[name][1]
        def back?(link) = column(link.from) - column(link.to) >= 2
        def paired?(link) = @pairs.key?([link.to, link.from])

        def short(link)
          from = @nodes[link.from]
          to = @nodes[link.to]
          rows = (row(link.from) - row(link.to)).abs
          return arc(link, from, to, rows) if from.x == to.x && rows > 1

          route = paired?(link) ? curve(link, from, to, BULGE) : straight(link, from, to)
          clear?(route) ? route : beside_columns(link, from, to)
        end

        def clear?(route)
          @nodes.none? do |name, node|
            name != route.link.from && name != route.link.to &&
              Geometry.crosses?(route.points, Geometry.grow(node.bounds, CLEARANCE))
          end
        end

        def straight(link, from, to)
          dx, dy = Geometry.unit([from.x, from.y], [to.x, to.y])
          line(link, from.edge_point(dx, dy), to.edge_point(-dx, -dy))
        end

        def line(link, start, tip)
          dx = tip[0] - start[0]
          dy = tip[1] - start[1]
          Route.build(link, [[:M, *start], [:L, *tip]], :beside, dx.positive? || (dx.zero? && dy.positive?) ? 1 : -1)
        end

        # A steep line would cut through the neighbors of its ends, so it runs only between the columns.
        def beside_columns(link, from, to)
          side = to.x <=> from.x
          dy = paired?(link) ? -8 * side : 0
          start = [from.side_point(side, dy), *past_neighbors(from, side, dy)]
          finish = [*past_neighbors(to, -side, dy), to.side_point(-side, dy)]
          return line(link, start.first, finish.last) if start.one? && finish.one?

          Route.build(link, rounded(start + finish), :beside, side)
        end

        # Where the line leaves the row of a state that is narrower than its column.
        def past_neighbors(node, side, dy)
          edge = @edges[column(node.state.name)]
          [[node.x + (side * (edge + CLEARANCE)), node.y + dy]] if edge - node.half > CLEARANCE
        end

        # bulge is positive to the left of the direction of travel.
        def curve(link, from, to, bulge)
          dx, dy = Geometry.unit([from.x, from.y], [to.x, to.y])
          length = Geometry.distance([from.x, from.y], [to.x, to.y])
          first, second = [0.3, 0.7].map do |t|
            [from.x + (dx * length * t) + (dy * bulge), from.y + (dy * length * t) - (dx * bulge)]
          end
          start = from.edge_point(*Geometry.unit([from.x, from.y], first))
          tip = to.edge_point(*Geometry.unit([to.x, to.y], second))
          Route.build(link, [[:M, *start], [:C, *first, *second, *tip]], :beside, bulge <=> 0)
        end

        # Swells to the right of the column in both directions, more when a long state is in the way.
        def arc(link, from, to, rows)
          upward = to.y < from.y
          bulge = Router.arc_bulge(rows, upward) + @edges[column(link.from)] - Theme::STATE_RADIUS
          tries = ARC_SCALES.lazy.map { curve(link, from, to, (upward ? -bulge : bulge) * it) }
          tries.find { clear?(it) } || tries.first
        end

        def self_loop(link, routes)
          node = @nodes[link.from]
          taken = attached_angles(node, routes)
          free = LOOP_ANGLES.select { |angle| taken.none? { (((it - angle + 180) % 360) - 180).abs < 40 } }
          tries = (free + LOOP_ANGLES).uniq.map { loop_at(link, node, it) }
          tries.first(free.size).find { clear?(it) } || tries.first
        end

        # The directions in which other arrows touch the state.
        def attached_angles(node, routes)
          name = node.state.name
          points = routes.flat_map do |route|
            [(route.points.first if route.link.from == name), (route.tip if route.link.to == name)].compact
          end
          points.map do |x, y|
            dx = x - node.x
            Math.atan2(y - node.y, dx - dx.clamp(-node.cap, node.cap)) * 180 / Math::PI
          end
        end

        def loop_at(link, node, angle)
          ux = Math.cos(angle * Math::PI / 180).round(6)
          uy = Math.sin(angle * Math::PI / 180).round(6)
          cx = node.x + ((ux <=> 0) * node.cap)
          out = Theme::STATE_RADIUS + LOOP_HEIGHT
          # across is measured clockwise from the direction of the loop.
          at = ->(away, across) { [cx + (ux * away) - (uy * across), node.y + (uy * away) + (ux * across)] }
          ops = [[:M, *at[22, -9]], [:C, *at[out, -26], *at[out, 26], *at[22.5, 9]]]
          Route.build(link, ops, :loop, [cx, node.y, ux, uy])
        end

        # Arrows that go back two or more columns run below the states, or above when that is less obstructed.
        def lanes(links, loops)
          used = Hash.new(0)
          links.sort_by.with_index { |link, i| [column(link.from) - column(link.to), i] }.map do |link|
            direction = blocked(link, 1) <= blocked(link, -1) ? 1 : -1
            index = used[direction]
            used[direction] += 1
            y = lane_start(direction, loops) + (direction * index * LANE_STEP)
            lane(link, direction, y, index)
          end
        end

        def blocked(link, direction) = [link.from, link.to].count { behind?(it, direction) }

        # Whether another state of the column lies between this one and the lane.
        def behind?(name, direction) = row(name) != (direction == 1 ? @sizes[column(name)] - 1 : 0)

        def lane_start(direction, loops)
          states = @nodes.values.map { direction * (direction == 1 ? it.bottom : it.top) }.max + LANE
          # The label of a loop reaches 8px past the loop, and the lane keeps the same distance again.
          rings = loops.map { |route| (direction * (route.side[1] + (route.side[3] * 63))) + 20 }
          direction * [states, *rings].max
        end

        def lane(link, direction, y, index)
          from = @nodes[link.from]
          to = @nodes[link.to]
          shift = 4 + (8 * (index % 3))
          start = leave(from, direction, shift, index, -1, behind?(link.from, direction))
          finish = leave(to, direction, -shift, index, 1, behind?(link.to, direction))
          corners = [*start, [start.last[0], y], [finish.last[0], y], *finish.reverse]
          Route.build(link, rounded(corners), :on, 1)
        end

        # The points from the state toward the lane. When another state is in the way,
        # it leaves from the side and goes along the gap between the columns.
        def leave(node, direction, shift, index, side, blocked)
          return [node.end_point(direction, shift)] unless blocked

          start = node.side_point(side, direction * 10)
          gap = @edges[column(node.state.name)] + 16 + (7 * (index % 4))
          [start, [node.x + (side * gap), start[1]]]
        end

        def rounded(points)
          ops = [[:M, *points.first]]
          points.each_cons(3) do |before, corner, after|
            into = Geometry.unit(before, corner)
            out = Geometry.unit(corner, after)
            r = [CORNER, Geometry.distance(before, corner) / 2, Geometry.distance(corner, after) / 2].min
            near = ->(unit, distance) { [corner[0] + (unit[0] * distance), corner[1] + (unit[1] * distance)] }
            ops << [:L, *near[into, -r]] << [:C, *near[into, -r * 0.45], *near[out, r * 0.45], *near[out, r]]
          end
          ops << [:L, *points.last]
        end
      end
    end
  end
end
