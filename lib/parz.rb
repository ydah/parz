# frozen_string_literal: true

require_relative "parz/version"
require_relative "parz/error"
require_relative "parz/text_width"
require_relative "parz/theme"
require_relative "parz/scene"
require_relative "parz/svg"
require_relative "parz/model"
require_relative "parz/automaton"
require_relative "parz/shift_reduce"
require_relative "parz/layout/cells"
require_relative "parz/layout/linear"
require_relative "parz/layout/tree"
require_relative "parz/layout/table"
require_relative "parz/layout/code"
require_relative "parz/layout/trace"
require_relative "parz/layout/diagram"
require_relative "parz/layout"
require_relative "parz/dsl"
require_relative "parz/diagnosis"
require_relative "parz/reader"
require_relative "parz/lint"
require_relative "parz/cli"

module Parz
  # Reads a DSL file. The result has figures and errors.
  def self.read(path) = Reader.new(path).call

  # Renders a figure as an SVG string.
  def self.render(figure) = SvgRenderer.new(Layout.call(figure), figure.title).call
end
