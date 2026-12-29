# frozen_string_literal: true

require "test_helper"
require "stringio"
require "tmpdir"

class CliTest < Minitest::Test
  GOOD = 'figure("good", title: "A [good] one") { tape "ab" }'
  BAD = "figure \"bad\", title: \"t\" do\n  stack [\"a\"], color: \"red\"\nend"
  WIDE = 'figure("wide", title: "t") { tape "a" * 40 }'

  def test_build_writes_svg_files_and_prints_markdown
    in_dir("a.rb" => GOOD) do
      assert_equal [0, "![A \\[good\\] one](images/good.svg)\n", ""], parz("build", "a.rb")
      assert_match(/\A<svg /, File.read("images/good.svg"))
    end
  end

  def test_build_only_writes_selected_figures_once_in_definition_order
    in_dir("a.rb" => "#{WIDE}\n#{GOOD}", "b.rb" => 'figure("last", title: "Last") { tape "c" }') do
      status, out, err = parz("build", "a.rb", "b.rb", "--only", "last", "--only", "good", "--only", "last")
      assert_equal [0, ""], [status, err]
      assert_equal %w[good.svg last.svg], Dir.children("images").sort
      assert_equal "![A \\[good\\] one](images/good.svg)\n![Last](images/last.svg)\n", out
    end
  end

  def test_build_only_reports_all_unknown_figures_before_writing
    in_dir("a.rb" => GOOD) do
      status, out, err = parz("build", "a.rb", "--only", "good", "--only", "x", "--only", "y", "--only", "x")
      assert_equal [2, ""], [status, out]
      assert_equal "parz: no such figure: x, y\n", err.lines.first
      refute_path_exists "images"
    end
  end

  def test_build_only_reports_mistakes_in_unselected_figures
    in_dir("a.rb" => GOOD, "b.rb" => BAD) do
      status, _, err = parz("build", "a.rb", "b.rb", "--only", "good")
      assert_equal 1, status
      assert_includes err, "b.rb:2: color: is not allowed"
      refute_path_exists "images"
    end
  end

  def test_build_writes_nothing_when_there_is_a_mistake
    in_dir("a.rb" => GOOD, "b.rb" => BAD) do
      status, out, err = parz("build", "a.rb", "b.rb", "-o", "out")
      assert_equal [1, ""], [status, out]
      assert_includes err, "b.rb:2: color: is not allowed\n  Fix: "
      refute_path_exists "out"
    end
  end

  def test_build_rejects_a_name_used_in_two_files
    in_dir("a.rb" => GOOD, "b.rb" => GOOD) do
      status, _, err = parz("build", "a.rb", "b.rb")
      assert_equal 1, status
      assert_includes err, 'b.rb:1: figure "good" is already defined at a.rb:1'
    end
  end

  def test_build_png
    skip "rsvg-convert is not installed" unless system("rsvg-convert", "--version", out: File::NULL, err: File::NULL)

    in_dir("a.rb" => GOOD) do
      assert_equal [0, "![A \\[good\\] one](images/good.png)\n", ""], parz("build", "a.rb", "--png")
      assert_equal "\x89PNG".b, File.binread("images/good.png", 4)
    end
  end

  def test_build_png_without_rsvg_convert_keeps_the_svg_and_says_how_to_install_it
    in_dir("a.rb" => GOOD) do
      path = ENV.fetch("PATH")
      ENV["PATH"] = Dir.pwd
      status, _, err = parz("build", "a.rb", "--png")
      assert_equal 1, status
      assert_includes err, "librsvg"
      assert_path_exists "images/good.svg"
    ensure
      ENV["PATH"] = path
    end
  end

  def test_check
    in_dir("good.rb" => GOOD, "bad.rb" => BAD, "wide.rb" => WIDE) do
      assert_equal [0, "1 figure, 0 errors, 0 warnings\n", ""], parz("check", "good.rb")
      assert_equal 1, parz("check", "bad.rb").first
      status, out, = parz("check", "wide.rb")
      assert_equal 1, status
      assert_includes out, "wide.rb:1: figure wide: the figure is "
      refute_path_exists "images"
    end
  end

  def test_check_json
    in_dir("bad.rb" => BAD) do
      status, out, = parz("check", "bad.rb", "--json")
      report = JSON.parse(out, symbolize_names: true)
      assert_equal 1, status
      assert_equal({ file: "bad.rb", line: 2, code: "bad_argument", message: "color: is not allowed" },
                   report[:errors].first.except(:hint))
      assert_equal [0, []], report.values_at(:figures, :warnings)
    end
  end

  def test_wrong_usage_exits_with_two
    in_dir({}) do
      [[], ["draw"], ["check"], ["check", "no.rb"], ["build", "--color"]].each do |args|
        status, out, err = parz(*args)
        assert_equal [2, ""], [status, out], args.inspect
        assert_includes err, "Usage: parz"
      end
    end
  end

  def test_help_in_a_command
    status, out, = parz("build", "--help")
    assert_equal 0, status
    assert_includes out, "build FILE..."
  end

  def test_build_prints_a_link_that_works_when_the_path_has_spaces
    in_dir("a.rb" => GOOD) do
      assert_equal "![A \\[good\\] one](<my images (1)/good.svg>)\n", parz("build", "a.rb", "-o", "my images (1)")[1]
    end
  end

  def test_names_that_are_not_ascii_work_in_the_c_locale
    dir = "\u{56F3}"
    in_dir("#{dir}.rb" => GOOD.sub("one", dir)) do
      args = ["build", "#{dir}.rb", "-o", dir].map { it.dup.force_encoding(Encoding::US_ASCII) }
      assert_equal "![A \\[good\\] #{dir}](#{dir}/good.svg)\n", parz(*args)[1]
      assert_equal 0, parz("check", "--json", args[1]).first
    end
  end

  def test_runs_keeps_non_ascii_input_in_the_c_locale
    source = <<~RUBY
      m = automaton { state :s, start: true }
      figure("runs", title: "Inputs") { runs m, ["あい", ["あ"]] }
    RUBY
    in_dir("a.rb" => source) do
      exe = File.expand_path("../exe/parz", __dir__)
      assert system({ "LC_ALL" => "C" }, RbConfig.ruby, "-I#{File.expand_path("../lib", __dir__)}", exe,
                    "build", "a.rb", out: File::NULL)
      svg = File.read("images/runs.svg", encoding: "UTF-8")
      assert_includes svg, "あい"
      assert_includes svg, "no transition on &quot;あ&quot;"
    end
  end

  def test_version
    assert_equal [0, "#{Parz::VERSION}\n", ""], parz("version")
  end

  private

  def parz(*args)
    out = StringIO.new
    err = StringIO.new
    [Parz::CLI.new(out:, err:).run(args), out.string, err.string]
  end

  def in_dir(files, &)
    Dir.mktmpdir do |dir|
      files.each { |name, source| File.write(File.join(dir, name), source) }
      Dir.chdir(dir, &)
    end
  end
end
