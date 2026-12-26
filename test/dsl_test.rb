# frozen_string_literal: true

require "test_helper"
require "tempfile"

class DslTest < Minitest::Test
  # Each source has exactly one mistake. The line and the code must be right, and the hint must say how to fix it.
  MISTAKES = {
    "an undeclared state" => [:unknown_state, 3, ":int", <<~RUBY],
      a = automaton do
        state :int, start: true
        edge :int, :imt, on: "0"
      end
      figure("x", title: "t") { diagram a }
    RUBY
    "a color" => [:bad_argument, 2, "current(...)", <<~RUBY],
      figure "x", title: "t" do
        stack ["a"], color: "red"
      end
    RUBY
    "an unknown keyword" => [:bad_argument, 1, "label:", 'figure("x", title: "t") { queue ["a"], head: 1 }'],
    "a missing keyword" => [:bad_argument, 1, "add title:", 'figure("x") { queue ["a"] }'],
    "too many arguments" => [:bad_argument, 1, "write 1", 'figure("x", title: "t") { queue "a", "b" }'],
    "a misspelled command" => [:unknown_word, 1, "queue", 'figure("x", title: "t") { quue ["a"] }'],
    "a misspelled variable" => [:unknown_word, 2, "items", "items = %w[a]\nfigure(\"x\", title: \"t\") { queue itms }"],
    "a part outside figure" => [:unknown_word, 1, "inside figure", 'tape "abc"'],
    "a syntax error" => [:syntax, 2, "do ... end", "figure \"x\", title: \"t\" do\n  tape \"a\""],
    "nil items" => [:bad_value, 1, "string or an array", 'figure("x", title: "t") { stack nil }'],
    "an exception in the file" => [:bad_value, 1, "this line", 'Integer("x")'],
    "a missing library" => [:bad_value, 1, "this line", 'require "no/such/library"'],
    "a bad figure name" => [:bad_id, 1, "hyphens", 'figure("A b", title: "t") { tape "a" }'],
    "a repeated figure name" => [:dup_id, 2, "own name", <<~RUBY],
      figure("x", title: "t") { tape "a" }
      figure("x", title: "t") { tape "a" }
    RUBY
    "an empty figure" => [:empty, 1, "tape", 'figure("x", title: "t") {}'],
    "an empty step" => [:empty, 1, "tape", 'figure("x", title: "t") { step("s") {} }'],
    "parts in and out of step" => [:mixed_steps, 1, "inside a step", <<~RUBY],
      figure("x", title: "t") { tape "a"; step("s") { tape "a" } }
    RUBY
    "a state declared twice" => [:dup_state, 3, "once", <<~RUBY],
      automaton do
        state :a, start: true
        state :a
      end
    RUBY
    "no start state" => [:no_start, 1, "start: true", "automaton { state :a }"],
    "a bad on:" => [:bad_value, 3, ":eps", <<~RUBY],
      automaton do
        state :a, start: true
        edge :a, :a, on: :NUM
      end
    RUBY
    "a read: that gets stuck" => [:stuck, 2, "edge", <<~RUBY],
      a = automaton { state :a, start: true; edge :a, :a, on: "x" }
      figure("x", title: "t") { diagram a, read: "xy" }
    RUBY
    "a shift with no input" => [:no_token, 1, "remove this shift", "shift_reduce([]) { shift }"],
    "an unreadable rule" => [:bad_rule, 1, "E -> E + E", 'shift_reduce("a") { shift; reduce "E = a" }'],
    "a rule that does not match" => [:reduce_mismatch, 1, "the stack is a",
                                     'shift_reduce("a") { shift; reduce "E -> b" }'],
    "an early accept" => [:not_accepted, 1, "one item", 'shift_reduce("ab") { shift; accept }'],
    "a wrong number of cells" => [:cell_count, 1, "nil",
                                  'figure("x", title: "t") { table { header "a", "b"; row "1" } }'],
    "a pointer outside the array" => [:out_of_range, 1, "0 to 1", <<~RUBY],
      figure("x", title: "t") { array [1, 2], pointers: { i: 2 } }
    RUBY
    "an ambiguous at:" => [:ambiguous_line, 1, "exactly one line", <<~'RUBY']
      figure("x", title: "t") { code "a\na", at: "a" }
    RUBY
  }.freeze

  MISTAKES.each do |name, (code, line, hint, source)|
    define_method("test_reports_#{name.tr(" ", "_")}") do
      errors = read(source).errors
      assert_equal [[code, line]], errors.map { [it.code, it.line] }, errors.map(&:report).join("\n")
      assert_includes errors.first.hint, hint
    end
  end

  def test_reports_mistakes_in_several_figures_at_once
    result = read(<<~RUBY)
      figure("a", title: "t") { stack ["x"], color: "red" }
      figure("b", title: "t") { tape "ok" }
      figure("c", title: "t") { tpe "x" }
    RUBY
    assert_equal [1, 3], result.errors.map(&:line)
    assert_equal ["b"], result.figures.map(&:id)
  end

  def test_a_broken_definition_does_not_hide_later_mistakes_or_repeat_itself
    result = read(<<~RUBY)
      a = automaton { state :a }
      figure("a", title: "t") { trace a, "x" }
      figure("b", title: "t") { tpe "x" }
    RUBY
    assert_equal %i[no_start unknown_word], result.errors.map(&:code)
  end

  def test_a_method_defined_in_one_file_does_not_leak_into_the_next
    assert_empty read("def helper = 'ab'\nx = helper\nfigure('x', title: 't') { tape x }").errors
    assert_equal [:unknown_word], read("x = helper").errors.map(&:code)
  end

  def test_a_bug_outside_the_dsl_file_is_not_reported_as_a_mistake
    assert_raises(NoMethodError) { Parz::Diagnosis.new(NoMethodError.new("bug"), "x.rb", []).error }
  end

  private

  def read(source)
    Tempfile.create(["figures", ".rb"]) do |f|
      f.write(source)
      f.close
      Parz.read(f.path)
    end
  end
end
