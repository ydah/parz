# frozen_string_literal: true

require "fileutils"
require "json"
require "optparse"

module Parz
  # The parz command. run returns the exit status: 0 for success, 1 for mistakes in the DSL or
  # warnings from check, 2 for wrong usage.
  class CLI
    USAGE = <<~TEXT
      Usage: parz COMMAND

        build FILE... [-o DIR] [--png]  write the figures to DIR (default: images) and print Markdown links
          --only ID                     build only this figure (repeat to select more)
        check FILE... [--json]          report errors and hard-to-read places without writing anything
        guide                           print the guide to give to an AI assistant
        version                         print the version
    TEXT
    GUIDE = File.expand_path("guide.md", __dir__)

    class UsageError < StandardError; end

    def initialize(out: $stdout, err: $stderr)
      @out = out
      @err = err
    end

    def run(argv)
      command, *args = argv.map { utf8(it) }
      command = "help" if args.intersect?(%w[-h --help])
      case command
      when "build" then build(args)
      when "check" then check(args)
      when "guide" then print_text(File.read(GUIDE, encoding: "UTF-8"))
      when "version" then print_text(VERSION)
      when "help", "--help", "-h" then print_text(USAGE)
      else raise UsageError, command ? "unknown command: #{command}" : "no command given"
      end
    rescue UsageError, OptionParser::ParseError => e
      @err.puts "parz: #{e.message}", USAGE
      2
    rescue SystemCallError => e
      @err.puts "parz: #{e.message}"
      1
    end

    private

    # Ruby labels arguments with the locale, which is US-ASCII when LC_ALL is C.
    def utf8(argument) = argument.ascii_only? ? argument : argument.dup.force_encoding(Encoding::UTF_8)

    def print_text(text)
      @out.puts text
      0
    end

    def build(args)
      options = { dir: "images", png: false }
      only = []
      files = parse(args) do |o|
        o.on("-o DIR") { options[:dir] = it }
        o.on("--png") { options[:png] = true }
        o.on("--only ID") { only << it }
      end
      figures, errors = read(files)
      return report_errors(errors) if errors.any?

      unless only.empty?
        missing = only.uniq - figures.map { |_, figure| figure.id }
        raise UsageError, "no such figure: #{missing.join(", ")}" if missing.any?

        figures.select! { |_, figure| only.include?(figure.id) }
      end

      paths = write(figures, options[:dir])
      return link(figures, paths) unless options[:png]

      convert(paths) ? link(figures, paths.map { png(it) }) : 1
    end

    def check(args)
      json = false
      files = parse(args) { |o| o.on("--json") { json = true } }
      figures, errors = read(files)
      warnings = figures.flat_map { |file, figure| lint(file, figure) }
      json ? report_json(figures, errors, warnings) : report(figures, errors, warnings)
      errors.empty? && warnings.empty? ? 0 : 1
    end

    def parse(args, &)
      options = OptionParser.new(&)
      options.on("--version") { raise UsageError, "write parz version" }
      files = options.parse(args)
      raise UsageError, "no files given" if files.empty?

      missing = files.reject { File.file?(it) }
      raise UsageError, "no such file: #{missing.join(", ")}" if missing.any?

      files
    end

    # Returns [[file, figure], ...] and the errors.
    def read(files)
      ids = {}
      results = files.uniq.map { [it, Reader.new(it, ids).call] }
      figures = results.flat_map { |file, result| result.figures.map { [file, it] } }
      [figures, results.flat_map { |_, result| result.errors }]
    end

    def lint(file, figure)
      Lint.call(Layout.call(figure)).map do |warning|
        found = Error.new(warning.code, "figure #{figure.id}: #{warning.message}", warning.hint)
        found.file = file
        found.line = figure.line
        found
      end
    end

    # Renders every figure before writing the first one.
    def write(figures, dir)
      svgs = figures.map { |_, figure| [File.join(dir, "#{figure.id}.svg"), Parz.render(figure)] }
      FileUtils.mkdir_p(dir)
      svgs.each { |path, svg| File.write(path, svg) }.map(&:first)
    end

    def png(path) = path.sub(/\.svg\z/, ".png")

    def convert(paths)
      paths.all? do |path|
        done = system("rsvg-convert", "-z", "2", path, "-o", png(path))
        @err.puts "parz: rsvg-convert is not installed; the SVG files are written", INSTALL if done.nil?
        @err.puts "parz: rsvg-convert could not convert #{path}" if done == false
        done
      end
    end
    INSTALL = "  Fix: run brew install librsvg (macOS) or apt install librsvg2-bin (Debian, Ubuntu)"
    private_constant :INSTALL

    def link(figures, paths)
      figures.zip(paths) do |(_, figure), path|
        path = "<#{path}>" if path.match?(/[\s()]/)
        @out.puts "![#{figure.title.gsub(/[\[\]\\]/) { "\\#{it}" }}](#{path})"
      end
      0
    end

    def report_errors(errors)
      @err.puts errors.map(&:report), summary(0, errors, [])
      1
    end

    def report(figures, errors, warnings)
      @out.puts errors.map(&:report), warnings.map(&:report), summary(figures.size, errors, warnings)
    end

    def report_json(figures, errors, warnings)
      @out.puts JSON.pretty_generate(figures: figures.size, errors: errors.map(&:to_h), warnings: warnings.map(&:to_h))
    end

    def summary(figures, errors, warnings)
      { "figure" => figures, "error" => errors.size, "warning" => warnings.size }
        .map { |word, count| "#{count} #{word}#{"s" unless count == 1}" }.join(", ")
    end
  end
end
