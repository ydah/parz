# frozen_string_literal: true

module Parz
  # Runs a DSL file and collects its figures and errors.
  class Reader
    Result = Data.define(:figures, :errors)

    def initialize(path)
      @path = path
      @figures = []
      @errors = []
    end

    def call
      Dsl::Root.new(self).scope.eval(File.read(@path, encoding: "UTF-8"), @path, 1)
      Result.new(@figures.freeze, @errors.freeze)
    end

    def figure(_id)
      @figures << yield
      nil
    end
  end
end
