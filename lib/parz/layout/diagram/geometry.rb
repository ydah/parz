# frozen_string_literal: true

module Parz
  module Layout
    class Diagram
      # A placed state. (x, y) is its center.
      Node = Data.define(:state, :x, :y, :w) do
        def half = w / 2.0
        def left = x - half
        def right = x + half
        def top = y - Theme::STATE_RADIUS
        def bottom = y + Theme::STATE_RADIUS
        def bounds = [left, top, right, bottom]

        # Distance from the center to the centers of the round ends.
        def cap = half - Theme::STATE_RADIUS

        # Where a ray from the center along the unit vector (dx, dy) leaves the outline, plus a 1px gap.
        def edge_point(dx, dy)
          r = Theme::STATE_RADIUS + 1
          t = r / dy.abs if dy.nonzero?
          unless t && (dx * t).abs <= cap
            along = dx.abs * cap
            t = along + Math.sqrt((along**2) - (cap**2) + (r**2))
          end
          [x + (dx * t), y + (dy * t)]
        end

        # A point on the side of the outline. side is 1 for right and -1 for left.
        def side_point(side, dy) = [x + (side * (cap + drop(dy))), y + dy]

        # A point on the bottom (direction 1) or the top (direction -1) of the outline.
        def end_point(direction, dx) = [x + dx, y + (direction * drop(dx))]

        private

        def drop(offset) = Math.sqrt(((Theme::STATE_RADIUS + 1)**2) - (offset**2))
      end

      module Geometry
        SAMPLES = 16

        module_function

        def distance(from, to) = Math.hypot(to[0] - from[0], to[1] - from[1])

        def unit(from, to)
          length = distance(from, to)
          [(to[0] - from[0]) / length, (to[1] - from[1]) / length]
        end

        # Path operations as a polyline.
        def flatten(ops)
          ops.each_with_object([]) do |(op, *xy), points|
            op == :C ? points.concat(curve(points.last, xy)) : points << xy
          end
        end

        def curve(start, (x1, y1, x2, y2, x3, y3))
          x0, y0 = start
          (1..SAMPLES).map do |i|
            t = i / SAMPLES.to_f
            u = 1 - t
            a = u**3
            b = 3 * u * u * t
            c = 3 * u * t * t
            d = t**3
            [(a * x0) + (b * x1) + (c * x2) + (d * x3), (a * y0) + (b * y1) + (c * y2) + (d * y3)]
          end
        end

        def bounds(points)
          xs, ys = points.transpose
          [xs.min, ys.min, xs.max, ys.max]
        end

        def grow(box, by) = [box[0] - by, box[1] - by, box[2] + by, box[3] + by]

        def overlap?(a, b) = a[0] < b[2] && b[0] < a[2] && a[1] < b[3] && b[1] < a[3]

        def crosses?(points, box) = points.each_cons(2).any? { |a, b| segment_in?(a, b, box) }

        # Clips the segment against the box, one axis at a time.
        def segment_in?(from, to, box)
          enter = 0.0
          leave = 1.0
          2.times do |axis|
            start = from[axis]
            delta = to[axis] - start
            low = box[axis] - start
            high = box[axis + 2] - start
            if delta.zero?
              return false if low >= 0 || high <= 0
            else
              near, far = [low / delta, high / delta].minmax
              enter = near if near > enter
              leave = far if far < leave
            end
          end
          enter < leave
        end

        # The point at a fraction of the curve parameter, and the direction there.
        def step(points, fraction)
          i, rest = ((points.size - 1) * fraction).divmod(1)
          from = points[i]
          to = points[i + 1]
          [[from[0] + ((to[0] - from[0]) * rest), from[1] + ((to[1] - from[1]) * rest)], unit(from, to)]
        end

        # The point at a fraction of the length of a polyline, and the direction there.
        def at(points, fraction)
          lengths = points.each_cons(2).map { |a, b| distance(a, b) }
          rest = lengths.sum * fraction
          i = lengths.index { |length| (rest -= length) <= 0 } || (lengths.size - 1)
          from = points[i]
          to = points[i + 1]
          back = lengths[i].zero? ? 0 : rest / lengths[i]
          [[to[0] + ((to[0] - from[0]) * back), to[1] + ((to[1] - from[1]) * back)], unit(from, to)]
        end
      end
    end
  end
end
