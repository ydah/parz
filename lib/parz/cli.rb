# frozen_string_literal: true

require "fileutils"
require "optparse"

module Parz
  class CLI
    def initialize(out: $stdout, err: $stderr)
      @out = out
      @err = err
    end

    # Returns the exit status.
    def run(argv)
      command, *args = argv
      case command
      when "build" then build(args)
      when "version" then version
      else
        @err.puts "Usage: parz build FILE... [-o DIR]"
        2
      end
    end

    private

    def build(args)
      dir = "images"
      files = OptionParser.new { |o| o.on("-o DIR") { dir = it } }.parse(args)
      FileUtils.mkdir_p(dir)
      files.flat_map { Parz.read(it).figures }.each do |figure|
        path = File.join(dir, "#{figure.id}.svg")
        File.write(path, Parz.render(figure))
        @out.puts "![#{figure.title}](#{path})"
      end
      0
    end

    def version
      @out.puts VERSION
      0
    end
  end
end
