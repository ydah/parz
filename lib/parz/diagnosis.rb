# frozen_string_literal: true

require "English"
require "did_you_mean"

module Parz
  # Rewrites an exception raised by a DSL file as an Error with a line number and a fix.
  class Diagnosis
    STYLE = %w[color colour fill stroke style class font size width height x y w h dx dy position radius direction
               background bold].freeze

    # scope is the binding of the top level of the file.
    def initialize(exception, path, scope)
      @exception = exception
      @path = path
      @scope = scope
    end

    # Raises the exception again when no line of the DSL file is involved, because that is a bug in this gem.
    def error
      found = translate
      found.file = @path
      found.line = line or raise @exception
      found
    end

    private

    # Ruby colors the message of a syntax error in a terminal.
    def message = @exception.message.gsub(/\e\[[\d;]*m/, "")

    def line
      return syntax_line if @exception.is_a?(SyntaxError) && syntax_line

      @exception.backtrace_locations&.find { it.path == @path }&.lineno
    end

    def syntax_line = message[/\A#{Regexp.escape(@path)}:(\d+):/, 1]&.to_i

    def translate
      case @exception
      when Error then @exception
      when SyntaxError then syntax
      when SystemExit then Error.new(:bad_value, "the file ends parz here", "remove exit or abort")
      when NameError then raised_in_file? ? unknown_word : bad_value
      when ArgumentError then command ? bad_argument : bad_value
      else bad_value
      end
    end

    def raised_in_file? = @exception.backtrace_locations&.first&.path == @path

    def syntax
      return bad_value unless syntax_line

      reason = message[/^\s*\|\s*\^~*\s*(.+)$/, 1] || message.lines.first.chomp
      Error.new(:syntax, "Ruby cannot read this file: #{reason}",
                "check the brackets, quotes, and do ... end around this line")
    end

    def unknown_word
      name = @exception.name.to_s
      scope = Dsl::SCOPES.find { |_, scope_class| receiver.is_a?(scope_class) }&.first
      return bad_value if scope.nil? || name.empty?

      Error.new(:unknown_word, "there is no command or variable named #{name}", word_hint(name, scope))
    end

    # nil when the exception was made by hand, without a receiver.
    def receiver
      @exception.receiver
    rescue ArgumentError
      nil
    end

    def word_hint(name, scope)
      return "a def works only outside figure; write #{name} = ->(x) { ... } and call #{name}.(x)" if top_method?(name)

      home = Dsl::SCOPES.except("file").find { |_, scope_class| Dsl.commands(scope_class).include?(name.to_sym) }&.first
      return "#{name} goes inside #{home} do ... end" if home && home != scope
      return "#{name} goes outside #{scope} do ... end" if Dsl.commands(Dsl::FileScope).include?(name.to_sym)

      words = Dsl.commands(Dsl::SCOPES[scope]) + @scope.local_variables
      near = DidYouMean::SpellChecker.new(dictionary: words).correct(name).first
      near ? "did you mean #{near}?" : "the commands here are #{Dsl.commands(Dsl::SCOPES[scope]).sort.join(", ")}"
    end

    def top_method?(name) = @scope.receiver.singleton_methods(false).include?(name.to_sym)

    # The DSL command that rejected its arguments, or nil when the error comes from other code.
    def command
      top = @exception.backtrace_locations&.first
      return unless top&.path == Dsl::PATH

      name = top.base_label.to_sym
      Dsl::SCOPES.values.find { Dsl.commands(it).include?(name) }&.instance_method(name)
    end

    def bad_argument
      # Ruby reports each kind of mistake only in the text of the message.
      case message
      when /\Aunknown keyword/ then unknown_keyword(keywords)
      when /given (?<given>\d+), expected (?<expected>[\d.+]+)/ then wrong_count($LAST_MATCH_INFO)
      when /keywords?: / then missing_keyword(keywords)
      else bad_value
      end
    end

    def wrong_count(match)
      expected = match[:expected].sub("..", " to ").sub("+", " or more")
      Error.new(:bad_argument, "#{command.name} got #{match[:given]} arguments and takes #{expected}",
                "write #{usage}")
    end

    # Such as "edge from, to, on: ...".
    def usage
      words = command.parameters.filter_map do |kind, name|
        case kind
        when :req, :opt then name.to_s
        when :keyreq then "#{name}: ..."
        when :rest then "#{name}, ..."
        end
      end
      [command.name, words.join(", ")].join(" ").strip
    end

    def keywords = message[/keywords?: ([^)]+)/, 1].delete(":").split(", ")

    def unknown_keyword(names)
      list = names.map { "#{it}:" }.join(", ")
      allowed = command.parameters.filter_map { |kind, name| "#{name}:" if kind.start_with?("key") }
      hint = if names.intersect?(STYLE)
               "colors, sizes, and positions cannot be set; wrap the item in current(...) or another role"
             elsif allowed.empty? then "#{command.name} takes no keywords"
             else
               "#{command.name} takes #{allowed.join(", ")}"
             end
      Error.new(:bad_argument, "#{list} is not allowed", hint)
    end

    def missing_keyword(names)
      list = names.map { "#{it}:" }.join(", ")
      Error.new(:bad_argument, "#{command.name} needs #{list}", "add #{list}")
    end

    def bad_value
      reason = message.lines.first.to_s.chomp
      Error.new(:bad_value, "#{@exception.class}: #{reason}", "check the values on this line")
    end
  end
end
