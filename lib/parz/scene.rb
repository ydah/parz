# frozen_string_literal: true

module Parz
  Rect = Data.define(:x, :y, :w, :h, :rx, :fill, :stroke, :width, :dash) do
    def initialize(x:, y:, w:, h:, rx: 0, fill: nil, stroke: nil, width: nil, dash: nil) = super

    def move(dx, dy) = with(x: x + dx, y: y + dy)
    def bounds = [x, y, x + w, y + h]
  end

  # y is the vertical center of the text. unclear marks a label that a reader could take for another arrow's.
  Text = Data.define(:x, :y, :text, :font, :anchor, :unclear) do
    def initialize(x:, y:, text:, font:, anchor: :middle, unclear: false) = super

    def move(dx, dy) = with(x: x + dx, y: y + dy)

    def bounds
      w = TextWidth.of(text, font)
      left = { start: x, middle: x - (w / 2.0), end: x - w }.fetch(anchor)
      half = font.size * 0.6
      [left, y - half, left + w, y + half]
    end
  end

  # points looks like [[:M, x, y], [:L, x, y], [:C, x1, y1, x2, y2, x, y], [:Z]].
  Path = Data.define(:points, :fill, :stroke, :width, :dash) do
    def initialize(points:, fill: nil, stroke: nil, width: nil, dash: nil) = super

    def move(dx, dy)
      with(points: points.map do |op, *xy|
        [op, *xy.each_slice(2).flat_map { |x, y| [x + dx, y + dy] }]
      end)
    end

    # Includes the control points of curves, so it is slightly larger than the drawn path.
    def bounds
      xs, ys = points.flat_map { |_, *xy| xy.each_slice(2).to_a }.transpose
      [xs.min, ys.min, xs.max, ys.max]
    end
  end

  Box = Data.define(:w, :h, :shapes) do
    def self.fit(shapes)
      return new(0, 0, []) if shapes.empty?

      lefts, tops, rights, bottoms = shapes.map(&:bounds).transpose
      left = lefts.min
      top = tops.min
      new((rights.max - left).ceil, (bottoms.max - top).ceil, translate(shapes, -left, -top))
    end

    def self.translate(shapes, dx, dy)
      return shapes.dup if dx.zero? && dy.zero?

      shapes.map { it.move(dx, dy) }
    end

    def move(dx, dy) = Box.translate(shapes, dx, dy)
  end
end
