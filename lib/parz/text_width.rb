# frozen_string_literal: true

module Parz
  # Estimates text width without looking at real fonts: 0.61em for ASCII in the monospace font, 1em for the rest.
  # Letters of the proportional font differ in width. These are the widths in bold Hiragino Sans, the widest one.
  module TextWidth
    ASCII = 0.61
    CAPITAL = 0.78
    WIDEST = 1.0
    NARROW = 0.4
    OTHER = 1.0

    module_function

    def of(text, font)
      text = text.to_s
      proportional = font.family == Theme::SANS
      return (text.bytesize * ASCII * font.size).ceil if !proportional && text.ascii_only? && !text.include?("\r\n")

      (text.each_grapheme_cluster.sum { em(it, proportional) } * font.size).ceil
    end

    def em(char, proportional)
      return OTHER unless char.ascii_only?
      return ASCII unless proportional

      case char
      when /[MWmw@%]/ then WIDEST
      when /[A-Z0-9]/ then CAPITAL
      when %r{[ .,:;'()/!-]} then NARROW
      else ASCII
      end
    end
  end
end
