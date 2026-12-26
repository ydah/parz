# frozen_string_literal: true

module Parz
  # Finds places that are hard to read. It looks only at the coordinates in a Box.
  module Lint
    Warning = Data.define(:code, :message, :hint)

    # A shape with its place in the drawing order.
    Item = Data.define(:order, :shape, :area) do
      def text = shape.text.inspect
    end

    # The bounds of a shape. Differences up to SLACK pixels do not count.
    Area = Data.define(:left, :top, :right, :bottom) do
      def overlap?(other)
        left + SLACK < other.right && other.left + SLACK < right &&
          top + SLACK < other.bottom && other.top + SLACK < bottom
      end

      def cover?(other)
        left - SLACK <= other.left && top - SLACK <= other.top &&
          right + SLACK >= other.right && bottom + SLACK >= other.bottom
      end

      def center = Area.new(*[(left + right) / 2, (top + bottom) / 2] * 2)
    end
    SLACK = 1

    # Items by grid square, so that only shapes close to each other are compared.
    class Grid
      SIZE = 64

      def initialize(items = [])
        @squares = Hash.new { |hash, key| hash[key] = [] }
        items.each { add(it) }
      end

      def add(item) = squares(item.area).each { @squares[it] << item }
      def near(area) = squares(area).flat_map { @squares.fetch(it, []) }.uniq(&:order)

      private

      def squares(area)
        columns = (area.left / SIZE).floor..(area.right / SIZE).floor
        columns.to_a.product(((area.top / SIZE).floor..(area.bottom / SIZE).floor).to_a)
      end
    end

    module_function

    def call(box)
      page = Area.new(0, 0, box.w, box.h)
      items = box.shapes.each_with_index.map { |shape, i| Item.new(i, shape, Area.new(*shape.bounds)) }
      texts = items.select { it.shape.is_a?(Text) }
      frames = items.select { it.shape.is_a?(Rect) && it.area != page }
      overlaps(texts) + crossings(texts, Grid.new(frames)) + unclear(texts) + outside(texts, page) + width(box)
    end

    def overlaps(texts)
      grid = Grid.new
      texts.flat_map do |text|
        found = grid.near(text.area).select { it.area.overlap?(text.area) }
        grid.add(text)
        found.map { Warning.new(:overlap, "#{it.text} and #{text.text} overlap", "shorten the text") }
      end
    end

    def crossings(texts, grid)
      texts.select { crossing?(it, grid.near(it.area)) }.map do |text|
        Warning.new(:crosses_border, "#{text.text} crosses a border", "shorten the text")
      end
    end

    # A filled frame under the text hides everything drawn before it.
    def crossing?(text, frames)
      under = frames.select { it.order < text.order && it.shape.fill && it.area.cover?(text.area.center) }
      first = under.map(&:order).max || 0
      frames.any? do |frame|
        frame.order >= first && frame.shape.stroke && frame.area.overlap?(text.area) && !frame.area.cover?(text.area)
      end
    end

    def unclear(texts)
      texts.select { it.shape.unclear }.map do |text|
        Warning.new(:unclear_label, "#{text.text} is as close to another arrow as to its own",
                    "shorten the labels on the arrows, or split the figure")
      end
    end

    def outside(texts, page)
      texts.reject { page.cover?(it.area) }.map do |text|
        Warning.new(:outside, "#{text.text} runs off the figure", "shorten the text")
      end
    end

    def width(box)
      return [] if box.w <= Theme::MAX_WIDTH

      [Warning.new(:too_wide, "the figure is #{box.w}px wide, over #{Theme::MAX_WIDTH}px",
                   "split the figure or shorten the labels; the text becomes too small in an article")]
    end
  end
end
