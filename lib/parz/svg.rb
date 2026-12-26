# frozen_string_literal: true

module Parz
  # Turns a Box into an SVG string. The same Box always gives the same bytes.
  class SvgRenderer
    ESCAPES = { "&" => "&amp;", "<" => "&lt;", ">" => "&gt;", '"' => "&quot;" }.freeze
    # Characters XML 1.0 does not allow.
    INVALID = /[^\t\n\r\u{20}-\u{D7FF}\u{E000}-\u{FFFD}\u{10000}-\u{10FFFF}]/

    def initialize(box, title)
      @box = box
      @title = escape(title)
    end

    def call
      w = @box.w
      h = @box.h
      <<~SVG
        <svg xmlns="http://www.w3.org/2000/svg" width="#{w}" height="#{h}" viewBox="0 0 #{w} #{h}" role="img" aria-label="#{@title}">
          <title>#{@title}</title>
        #{@box.shapes.map { "  #{element(it)}" }.join("\n")}
        </svg>
      SVG
    end

    private

    def element(shape)
      case shape
      when Rect then rect(shape)
      when Path then path(shape)
      when Text then text(shape)
      end
    end

    def rect(r)
      tag("rect", x: r.x, y: r.y, width: r.w, height: r.h, rx: (r.rx unless r.rx.zero?),
                  fill: r.fill || "none", stroke: r.stroke, "stroke-width": r.width, "stroke-dasharray": r.dash)
    end

    def path(p)
      d = p.points.map { |op, *xy| "#{op}#{xy.map { number(it) }.join(" ")}" }.join(" ")
      tag("path", d:, fill: p.fill || "none", stroke: p.stroke, "stroke-width": p.width,
                  "stroke-dasharray": p.dash, "stroke-linejoin": "round", "stroke-linecap": "round")
    end

    def text(t)
      font = t.font
      attributes = { x: t.x, y: t.y + (font.size * 0.35), "font-family": font.family, "font-size": font.size,
                     "font-weight": (700 if font.bold), fill: font.color,
                     "text-anchor": (t.anchor unless t.anchor == :start),
                     "xml:space": ("preserve" if t.text.match?(/\A | \z|  /)) }
      tag("text", **attributes) { escape(t.text) }
    end

    def tag(name, **attributes)
      attrs = attributes.compact.map { |k, v| %( #{k}="#{v.is_a?(Numeric) ? number(v) : v}") }.join
      block_given? ? "<#{name}#{attrs}>#{yield}</#{name}>" : "<#{name}#{attrs}/>"
    end

    def number(value)
      rounded = value.round(1)
      (rounded % 1).zero? ? rounded.to_i.to_s : rounded.to_s
    end

    def escape(text) = text.to_s.gsub(INVALID, "\u{FFFD}").gsub(/[&<>"]/, ESCAPES)
  end
end
