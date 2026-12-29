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
    "too many arguments" => [:bad_argument, 1, "write queue items", 'figure("x", title: "t") { queue "a", "b" }'],
    "a misspelled command" => [:unknown_word, 1, "queue", 'figure("x", title: "t") { quue ["a"] }'],
    "a misspelled variable" => [:unknown_word, 2, "items", "items = %w[a]\nfigure(\"x\", title: \"t\") { queue itms }"],
    "a part outside figure" => [:unknown_word, 1, "inside figure", 'tape "abc"'],
    "a syntax error" => [:syntax, 2, "do ... end", "figure \"x\", title: \"t\" do\n  tape \"a\""],
    "nil items" => [:bad_value, 1, "string or an array", 'figure("x", title: "t") { stack nil }'],
    "an exception in the file" => [:bad_value, 1, "this line", 'Integer("x")'],
    "a missing library" => [:bad_value, 1, "this line", 'require "no/such/library"'],
    "states joined by an arrow" => [:bad_argument, 3, "write edge from, to, on: ...", <<~RUBY],
      automaton do
        state :a, start: true
        edge :a => :a, on: "x"
      end
    RUBY
    "a range that goes down" => [:bad_value, 3, "a range such as", <<~RUBY],
      automaton do
        state :a, start: true
        edge :a, :a, on: "9".."0"
      end
    RUBY
    "a role on a label" => [:bad_value, 1, "a string", 'figure("x", title: "t") { tape "x", label: added("y") }'],
    "a broken title" => [:bad_value, 1, "UTF-8", 'figure("x", title: "\\xFF") { tape "x" }'],
    "a broken step title" => [:bad_value, 1, "UTF-8", 'figure("x", title: "t") { step("\\xFF") { tape "x" } }'],
    "an object as an item" => [:bad_value, 1, "a string", 'figure("x", title: "t") { stack [Object.new] }'],
    "an object as a tree" => [:bad_value, 1, "a string", 'figure("x", title: "t") { tree Object.new }'],
    "a tree that contains itself" => [:bad_value, 2, "cycle", <<~RUBY],
      a = ["x"]
      figure("x", title: "t") { tree(a << a) }
    RUBY
    "three items in one cell" => [:bad_value, 1, "one string", <<~RUBY],
      figure("x", title: "t") { table { header("a") || row(%w[x y z]) } }
    RUBY
    "a line number" => [:bad_value, 1, "a part of the line", 'figure("x", title: "t") { code "a", at: 1 }'],
    "a def used in figure" => [:unknown_word, 2, "tok = ->(x)", <<~RUBY],
      def tok(x) = x
      figure("x", title: "t") { tape tok("a") }
    RUBY
    "an automaton in figure" => [:unknown_word, 1, "outside figure", 'figure("x", title: "t") { automaton {} }'],
    "a NameError without a name" => [:bad_value, 1, "this line", 'raise NameError, "boom"'],
    "a NotImplementedError" => [:bad_value, 1, "this line", "raise NotImplementedError"],
    "endless recursion" => [:bad_value, 1, "this line", "def a = a()\na"],
    "exit" => [:bad_value, 1, "remove exit", "exit"],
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

  def test_false_is_not_an_empty_sequence
    result = read(<<~RUBY)
      a = automaton { state :start, start: true }
      figure("diagram", title: "t") { diagram a, read: false }
      figure("table", title: "t") { transitions a, read: "", rest: false }
      figure("tape", title: "t") { tape false }
      figure("valid", title: "t") { tape [false] }
    RUBY
    assert_equal([[2, :bad_value], [3, :bad_value], [4, :bad_value]], result.errors.map { [it.line, it.code] })
    assert_equal ["valid"], result.figures.map(&:id)
  end

  def test_a_broken_definition_does_not_hide_later_mistakes_or_repeat_itself
    result = read(<<~RUBY)
      a = automaton { state :a }
      figure("a", title: "t") { trace a, "x" }
      figure("b", title: "t") { tpe "x" }
    RUBY
    assert_equal %i[no_start unknown_word], result.errors.map(&:code)
  end

  def test_mistakes_in_the_arguments_of_figure_do_not_hide_later_ones
    errors = read(<<~RUBY).errors
      figure("a") { tape "a" }
      figure("b", title: "t", width: 1) { tape "a" }
      shift_reduce
      figure("c", title: "t") { stak "a" }
    RUBY
    assert_equal([[1, :bad_argument], [2, :bad_argument], [3, :bad_argument], [4, :unknown_word]],
                 errors.map { [it.line, it.code] })
  end

  def test_colors_in_the_message_of_a_syntax_error_do_not_hide_the_reason
    plain = "a.rb:1: syntax error found (SyntaxError)\n> 1 | a b: 1 c: 2\n    |        ^ unexpected label\n"
    [plain, plain.gsub("^", "\e[1;31m^\e[m")].each do |message|
      error = Parz::Diagnosis.new(SyntaxError.new(message), "a.rb", binding).error
      assert_equal [1, "Ruby cannot read this file: unexpected label"], [error.line, error.message]
    end
  end

  def test_runs_shows_the_last_states_and_verdict_for_each_input
    result = read(<<~RUBY)
      a = automaton do
        state :s, start: true
        state :a, label: "first", accept: true
        state :b
        edge :s, :b, on: "x"
        edge :s, :a, on: "x"
      end
      figure("cases", title: "Inputs") { runs a, ["", "x", "xyz"] }
    RUBY
    assert_empty result.errors
    table = result.figures.first.frames.first.parts.first
    assert_equal ["Input", "Last states", "Result"], table.header.map(&:text)
    expected = [['""', "s", "rejected"], ['"x"', "first, b", "accepted"],
                ['"xyz"', "first, b", 'no transition on "y"']]
    assert_equal(expected, table.rows.map { it.map(&:text) })
    assert_equal(%i[error added error], table.rows.map { it.last.role })
  end

  def test_runs_matches_token_kinds_and_displays_the_text
    result = read(<<~RUBY)
      a = automaton { state :s, start: true, accept: true; edge :s, :s, on: "NUM" }
      figure("tokens", title: "Inputs") { runs a, [[[:NUM, "42"]]], label: "Tokens" }
    RUBY
    assert_empty result.errors
    table = result.figures.first.frames.first.parts.first
    assert_equal "Tokens", table.label
    assert_equal '["NUM 42"]', table.rows.first.first.text
    assert_equal "accepted", table.rows.first.last.text
  end

  def test_runs_requires_a_nonempty_array_of_inputs
    errors = read(<<~RUBY).errors
      a = automaton { state :s, start: true }
      figure("empty", title: "t") { runs a, [] }
      figure("string", title: "t") { runs a, "x" }
      figure("bad", title: "t") { runs a, [nil] }
    RUBY
    assert_equal([[2, :bad_value], [3, :bad_value], [4, :bad_value]], errors.map { [it.line, it.code] })
  end

  def test_trace_limits_the_actions_and_keeps_the_original_step_numbers
    result = read(<<~RUBY)
      p = shift_reduce([[:NUM, "42"]]) { shift; reduce "E -> NUM"; accept }
      figure("range", title: "t") { trace p, steps: 1..2 }
      figure("exclusive", title: "t") { trace p, steps: 1...3 }
      figure("single", title: "t") { trace p, steps: 3 }
    RUBY
    assert_empty result.errors
    range, exclusive, single = result.figures
    assert_equal Parz.render(range), Parz.render(exclusive)
    labels = Parz::Layout.call(range).shapes.grep(Parz::Text).map(&:text)
    assert_equal %w[1 2], labels.grep(/\A\d\z/)
    assert_equal ["shift 42", "reduce E → NUM"], labels.grep(/\A(?:start|shift|reduce|accept)/)
    assert_includes labels, "NUM"
    assert_equal %w[3 accept], Parz::Layout.call(single).shapes.grep(Parz::Text).map(&:text).grep(/\A(?:\d|accept)\z/)
  end

  def test_reduce_accepts_the_arrow_shown_in_the_trace
    result = read(<<~RUBY)
      ascii = shift_reduce("x") { shift; reduce "B -> ε"; reduce "S -> x B"; accept }
      arrow = shift_reduce("x") { shift; reduce "B→ε"; reduce "S → x B"; accept }
      figure("ascii", title: "t") { trace ascii; tree ascii }
      figure("arrow", title: "t") { trace arrow; tree arrow }
    RUBY
    assert_empty result.errors
    assert_equal Parz.render(result.figures.first), Parz.render(result.figures.last)
  end

  def test_actions_after_accept_report_the_end_of_the_parse
    errors = read(<<~RUBY).errors
      shift_reduce("x") { shift; accept; shift }
      shift_reduce("x") { shift; accept; reduce "S -> y" }
      shift_reduce("x") { shift; accept; accept }
    RUBY
    assert_equal [1, 2, 3], errors.map(&:line)
    assert_equal [:not_accepted], errors.map(&:code).uniq
    errors.each { assert_includes it.hint, "last action" }
  end

  def test_tree_draws_the_forest_at_a_parser_step
    result = read(<<~RUBY)
      p = shift_reduce("ab") { shift; shift; reduce "S -> a b"; accept }
      figure("start", title: "t") { tree p, at: 0 }
      figure("shifted", title: "t") { tree p, at: 2 }
      figure("final", title: "t") { tree p }
    RUBY
    assert_empty result.errors
    assert_equal([[], %w[a b], ["S"]], result.figures.map { it.frames.first.parts.first.roots.map { |n| n.cell.text } })
  end

  def test_step_selection_rejects_invalid_steps_and_non_parser_inputs
    result = read(<<~RUBY)
      p = shift_reduce("x") { shift }
      m = automaton { state :s, start: true }
      figure("empty", title: "t") { trace p, steps: 1...1 }
      figure("past", title: "t") { trace p, steps: 0..2 }
      figure("negative", title: "t") { trace p, steps: -1 }
      figure("open", title: "t") { trace p, steps: 1.. }
      figure("fraction", title: "t") { trace p, steps: 0.5 }
      figure("tree-past", title: "t") { tree p, at: 2 }
      figure("tree-range", title: "t") { tree p, at: 0..1 }
      figure("raw", title: "t") { tree ["x"], at: 0 }
      figure("machine", title: "t") { trace m, "x", steps: 0 }
    RUBY
    assert_equal (3..11).to_a, result.errors.map(&:line)
    assert_equal [:out_of_range] * 7, result.errors.first(7).map(&:code)
    assert_equal %i[bad_argument bad_argument], result.errors.last(2).map(&:code)
  end

  def test_a_label_is_drawn_on_one_line
    figure = read('figure("x", title: "a\\nb") { tape "x", label: "waiting\\n  for input" }').figures.first
    assert_equal ["a b", "waiting for input"], [figure.title, figure.frames.first.parts.first.label]
  end

  def test_deep_tree_input_can_reuse_a_branch
    result = read(<<~RUBY)
      branch = "leaf"
      5000.times { branch = ["E", branch] }
      figure("deep", title: "t") { tree ["root", current(branch), branch] }
    RUBY
    assert_empty result.errors, result.errors.map(&:report).join
    left, right = result.figures.first.frames.first.parts.first.roots.first.children
    assert_equal :current, left.cell.role
    assert_nil right.cell.role
    5000.times { right = right.children.first }
    assert_equal "leaf", right.cell.text
  end

  def test_an_exclusive_range_shows_the_last_character_it_has
    label = ->(on) { Parz::Dsl::AutomatonScope.build { state(:a, start: true) || edge(:a, :a, on:) }.edges.first.label }
    assert_equal %w[a-d a-c a], ["a".."d", "a"..."d", "a"..."b"].map(&label)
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
