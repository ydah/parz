# frozen_string_literal: true

module Parz
  # A mistake in a DSL file. Reader fills in file and line.
  class Error < StandardError
    attr_reader :code, :hint
    attr_accessor :file, :line

    def initialize(code, message, hint)
      super(message)
      @code = code
      @hint = hint
    end

    def report = "#{file}:#{line}: #{message}\n  Fix: #{hint}"

    def to_h = { file:, line:, code: code.to_s, message:, hint: }
  end
end
