# frozen_string_literal: true

require_relative "diagram/geometry"
require_relative "diagram/columns"
require_relative "diagram/router"
require_relative "diagram/labels"

module Parz
  module Layout
    # Lays out a state diagram without external tools.
    class Diagram
      # The transitions between two states, drawn as one arrow.
      Link = Data.define(:from, :to, :label, :taken)

      COLUMN_GAP = 72
      LABEL_ROOM = 44
      ROW_GAP = 92
      ROW_GAP_WITH_LOOPS = 122
      SCALES = [1, 1.25, 1.5, 1.8].freeze
      ROUND_LIMIT = 30
      MIN_WIDTH = 60
      START_LENGTH = 30
      INNER_RING = 4

      Attempt = Data.define(:nodes, :routes, :labels) do
        def problems = labels.map(&:problem).compact
      end

      def initialize(part)
        @part = part
        @states = part.automaton.states.to_h { [it.name, it] }
        @links = part.automaton.edges.group_by { [it.from, it.to] }.map do |(from, to), edges|
          Link.new(from, to, edges.map(&:label).uniq.join(", "), edges.any? { part.taken.include?(it) })
        end
      end

      def call
        diagram = Box.fit(shapes)
        return diagram unless @part.tape

        tape = Linear.tape(@part.tape)
        Box.fit([*tape.shapes, *diagram.move(0, tape.h + Theme::PART_GAP_Y)])
      end

      def nodes = attempt.nodes.values

      # Labels without a good place, even at the widest spacing.
      def problems = attempt.problems

      # Every arrow as closely spaced points.
      def paths = attempt.routes.map { { edge: it.link.to_h, pts: dense(it.points) } }

      private

      def attempt
        @attempt ||= begin
          columns = Columns.new(@part.automaton, @links.map { [it.from, it.to] }).call
          tries = SCALES.each_with_object([]) do |scale, done|
            done << try(columns, scale) unless done.any? { it.problems.empty? }
          end
          tries.min_by.with_index { |attempt, i| [attempt.problems.count(:overlap), attempt.problems.size, i] }
        end
      end

      def try(columns, scale)
        nodes = place(columns, scale)
        routes = Router.new(columns, nodes, @links).call
        Attempt.new(nodes, routes, Labels.new(nodes.values, routes).call)
      end

      def place(columns, scale)
        widths = state_widths
        row_gap = row_gap(columns) * scale
        left = 0
        columns.zip(gaps(columns)).each_with_object({}) do |(names, gap), nodes|
          w = names.map { widths[it] }.max
          x = left + (w / 2.0)
          left += w + (gap * scale)
          names.each_with_index do |name, i|
            nodes[name] = Node.new(@states[name], x, (i - ((names.size - 1) / 2.0)) * row_gap, widths[name])
          end
        end
      end

      # Circles when every label is short, otherwise rounded rectangles for all, so the shapes are never mixed.
      def state_widths
        texts = @states.transform_values { TextWidth.of(it.label, Theme::STATE.size) }
        return texts.transform_values { Theme::STATE_RADIUS * 2 } if texts.values.max <= ROUND_LIMIT

        texts.transform_values { [it + 28, MIN_WIDTH].max }
      end

      def row_gap(columns)
        lower = columns.flat_map { it.drop(1) }
        @links.any? { it.from == it.to && lower.include?(it.from) } ? ROW_GAP_WITH_LOOPS : ROW_GAP
      end

      # The gap to the right of each column, wide enough for the labels that go there.
      def gaps(columns)
        spots = Columns.spots(columns)
        rooms = @links.group_by { |link| [link.from, link.to].map { spots[it][0] }.min }
        columns.each_index.map { |i| [COLUMN_GAP, *rooms.fetch(i, []).filter_map { room(it, spots) }].max }
      end

      def room(link, spots)
        (from_column, from_row), (to_column, to_row) = spots.values_at(link.from, link.to)
        return if link.from == link.to || (from_column - to_column).abs > 1

        text = Label.width(link.label) - 6
        rows = from_column == to_column ? (from_row - to_row).abs : 0
        text + LABEL_ROOM + (rows > 1 ? Router.arc_bulge(rows, to_row < from_row) * 0.75 : 0)
      end

      def shapes
        plain, taken = attempt.routes.partition { !it.link.taken }
        [*(plain + taken).flat_map { arrow(it) }, *start_arrow, *nodes.flat_map { state(it) },
         *attempt.labels.flat_map { label(it) }]
      end

      def arrow(route)
        look = Theme.role(route.link.taken ? :current : nil)
        x, y = route.tip
        dx, dy = route.direction
        *ops, (op, *last) = route.ops
        stopped = [*ops, [op, *last[0...-2], x - (dx * 6), y - (dy * 6)]]
        [Path.new(points: stopped, stroke: look.stroke, width: look.width),
         Cells.head(x, y, dx, dy, look.stroke, size: route.link.taken ? 11 : Cells::HEAD)]
      end

      def start_arrow
        node = nodes.find { it.state.start }
        Cells.arrow(node.left - START_LENGTH, node.left - 1, node.y)
      end

      def state(node)
        role = :current if @part.current.include?(node.state)
        look = Theme.role(role)
        h = Theme::STATE_RADIUS * 2
        ring = if node.state.accept
                 inset = INNER_RING
                 Rect.new(x: node.left + inset, y: node.top + inset, w: node.w - (inset * 2), h: h - (inset * 2),
                          rx: Theme::STATE_RADIUS - inset, stroke: look.stroke, width: 1.5)
               end
        [Cells.frame(role, node.left, node.top, node.w, h, rx: Theme::STATE_RADIUS), *ring,
         Text.new(x: node.x, y: node.y, text: node.state.label, font: Theme::STATE.with(color: look.text))]
      end

      def label(label)
        link = label.route.link
        font = link.taken ? Theme::EDGE.with(color: Theme.role(:current).text) : Theme::EDGE
        left, top, right, bottom = label.bounds
        under = Rect.new(x: left, y: top, w: right - left, h: bottom - top, fill: Theme::BACKGROUND) if label.behind
        [*under, Text.new(x: label.x, y: label.y, text: link.label, font:, unclear: label.problem == :unclear)]
      end

      def dense(points)
        points.each_cons(2).flat_map do |(x1, y1), (x2, y2)|
          steps = [(Math.hypot(x2 - x1, y2 - y1) / 5).ceil, 1].max
          (0..steps).map { |i| [x1 + ((x2 - x1) * i / steps), y1 + ((y2 - y1) * i / steps)] }
        end
      end
    end
  end
end
