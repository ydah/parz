# frozen_string_literal: true

module Parz
  # Runs a DSL file and collects its figures and errors.
  class Reader
    Result = Data.define(:figures, :errors)

    # ids maps the figure names used so far to where they are. Share it to find duplicates across files.
    def initialize(path, ids = {})
      @path = path.to_s
      @ids = ids
      @figures = []
      @errors = []
      @scope = Dsl::Root.new(self).scope
    end

    def call
      guard { @scope.eval(File.read(@path, encoding: "UTF-8"), @path, 1) }
      Result.new(@figures.freeze, @errors.freeze)
    end

    # Registers a figure and builds it. The block gets the line of the DSL file that defines it.
    def add(id)
      line = caller_locations.find { it.path == @path }.lineno
      register(id, line)
      @figures << yield(line)
      nil
    end

    # Runs a command of the file. After a mistake the file goes on with BROKEN, so that later figures are checked too.
    def define = guard { return yield } || Dsl::BROKEN

    private

    # Returns nil when the block raises.
    def guard
      yield
    rescue Dsl::Skipped
      nil
    rescue StandardError, ScriptError, SystemStackError, SystemExit => e
      @errors << Diagnosis.new(e, @path, @scope).error
      nil
    end

    def register(id, line)
      unless id.match?(/\A[a-z0-9-]+\z/)
        raise Error.new(:bad_id, "#{id.inspect} cannot be a figure name", "use only a-z, 0-9, and hyphens")
      end
      if @ids.key?(id)
        raise Error.new(:dup_id, "figure #{id.inspect} is already defined at #{@ids[id]}",
                        "give each figure its own name")
      end

      @ids[id] = "#{@path}:#{line}"
    end
  end
end
