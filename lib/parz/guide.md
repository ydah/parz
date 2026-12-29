# Writing the parz DSL (for AI assistants)

You write only the DSL. Do not write SVG. parz decides colors, sizes, and positions.

## Steps

1. Use "Choosing a command" to pick the command that fits what you want to show.
2. Write the DSL in `figures/ARTICLE.rb`.
3. Run `parz check figures/ARTICLE.rb` and fix the file until it reports 0 errors and 0 warnings.
4. Run `parz build figures/ARTICLE.rb -o images` and paste the printed `![...](...)` lines into the article.

## Choosing a command

| What you want to show | Command |
| --- | --- |
| How far the input has been read | `tape read: read_part, rest: remaining_part` |
| How states change | `diagram definition` |
| Which state each input leads to | `transitions definition` |
| How an automaton reads one input, step by step | `trace definition, "input"` |
| Which inputs an automaton accepts and where it stops | `runs definition, ["", "3.", "3.14", "3x"]` |
| Which state the automaton is in at one moment | `diagram definition, read: read_part, rest: remaining_part` |
| How shifts and reduces went | `trace parse` (write the parse with `shift_reduce`) |
| A few actions and the trees on the stack | `trace parse, steps: 4..6` and `tree parse, at: 5` |
| A parse tree, syntax tree, or binary tree | `tree` |
| A stack, queue, array, or linked list | `stack` / `queue` / `array` / `list` |
| A parse table, FIRST sets, or another table | `table` |
| What each part of some code does | `code` |
| Several parts changing together, moment by moment | separate the moments with `step` |

"definition" is a variable that holds the result of `automaton`, and "parse" one that holds the result of `shift_reduce`.

## Rules

- One `figure` becomes one SVG file. Use only a-z, 0-9, and hyphens in its name, and name it "subject-kind", such as `number-dfa` or `number-table`.
- Declare every state with `state` first, then connect them with `edge`. Exactly one state is the start state.
- Do not write the same automaton twice. Keep it in a variable and use it for the diagram, the table, and the trace.
- Use `trace`, not `step`, to show how an automaton or a shift-reduce parse goes on. `trace` already draws every moment.
- Wrap an item in a role to highlight it. There are only five: `current(being looked at)`, `done(already processed)`, `added(new)`, `removed(going away)`, and `error(wrong)`.
- There is no way to set colors or coordinates. `color:` and `x:` are errors.
- Put explanations in the article, not in the figure.
- The file runs as Ruby. Do any calculation outside `figure` and pass the result in a variable.

## Examples

### Input and read position

A string gives one cell per character, and an array one cell per element. Write `[kind, text]` to show the kind of a token below it.

```ruby
figure "lexer-position", title: "After reading let" do
  tape read: "let", rest: " x = 1"
end

figure "parser-position", title: "The next token is 20" do
  tape read: [[:NUM, "1"], "+"], rest: [[:NUM, "20"], "*", [:NUM, "3"]]
end
```

### Automata and state machines

`on:` takes a string, a range, a regexp, an array, `:eps` (ε), `:any`, or `:else` (when no other edge of the state applies).

```ruby
number = automaton do
  state :q0, start: true
  state :int, accept: true
  state :dot
  state :frac, accept: true

  edge :q0, :int, on: "0".."9"
  edge :int, :int, on: "0".."9"
  edge :int, :dot, on: "."
  edge :dot, :frac, on: "0".."9"
  edge :frac, :frac, on: "0".."9"
end

figure("number-dfa", title: "A DFA that reads integers and decimals") { diagram number }
figure("number-table", title: "Its transition table") { transitions number }
figure("number-trace", title: "Reading 3.14") { trace number, "3.14" }
figure("number-runs", title: "Which inputs are numbers?") { runs number, ["", "42", "3.14", "3.", "3x"] }
figure("number-now", title: "After reading 3.") { diagram number, read: "3.", rest: "14" }
```

When the input is not characters, write the name of each event as a string. Use `label:` for the name to display.

```ruby
article = automaton do
  state :draft, start: true
  state :review, label: "in review"
  state :published, accept: true
  edge :draft, :review, on: "submit"
  edge :review, :draft, on: "send back"
  edge :review, :published, on: "approve"
end

figure("article-states", title: "States of an article") { diagram article }
figure("article-trace", title: "Published after one rejection") do
  trace article, ["submit", "send back", "submit", "approve"]
end
```

### Shift and reduce

Write only the actions, in order. The stack, the remaining input, and the syntax tree follow from them.

```ruby
parse = shift_reduce %w[1 + 2] do
  shift
  reduce "E -> 1"
  shift
  shift
  reduce "E -> 2"
  reduce "E -> E + E"
  accept
end

figure("lr-trace", title: "Reading 1 + 2 with shift and reduce") { trace parse }
figure("lr-tree", title: "The finished syntax tree") { tree parse }
figure "lr-sum", title: "Before the final reduction" do
  trace parse, steps: 4..6
  tree parse, at: 5, label: "Stack after step 5"
end
```

Step 0 is the initial position. Each action adds one step. Use the original trace numbers for `steps:` and `at:`.

For a token written as `[:NUM, "1"]`, use the kind in the rule, as in `reduce "E -> NUM"`. Write `reduce "B -> ε"` for an empty right side. Both `->` and `→` work in rules.

### Trees

An array is a node (round) and a string is a token (square). The first element of an array is the name of the node, and the rest are its children. Write `nil` for the empty side of a binary tree.

```ruby
figure("ast", title: "Syntax tree of 1 + 2 * 3") { tree ["+", "1", ["*", "2", "3"]] }
figure("bst", title: "Binary search tree after inserting 14") do
  tree ["8", ["3", ["1"], ["6"]], ["10", nil, added(["14"])]]
end
```

### Data structures

Write a stack from bottom to top, and a queue starting from the side where items leave.

```ruby
figure("push", title: "After pushing 2") { stack ["E", "+", added("2")] }
figure("enqueue", title: "After adding C") { queue ["A", "B", added("C")] }
figure("search", title: "First step of a binary search") { array [2, 3, 5, 7, 11], pointers: { lo: 0, mid: 2, hi: 4 } }
figure("unlink", title: "Removing B") { list ["A", removed("B"), "C"] }
```

### Tables

Write `nil` for an empty cell.

```ruby
figure "lr-table", title: "A conflict in a parse table" do
  table do
    header "State", "NUM", "+", "$"
    row "0", "s2", nil, nil
    row "4", nil, error("s3/r1"), "r1"
  end
end
```

### Code and steps

`← note` at the end of a line becomes a note. `at:` takes a string found only on the current line.

```ruby
src = <<~CODE
  def expr
    left = term
    while peek == "+"   ← repeats while + follows
      advance
      left = [:+, left, term]
    end
    left
  end
CODE

figure "descent", title: "Recursive descent in progress" do
  step "expr calls term" do
    tape rest: %w[1 + 2]
    code src, at: "left = term"
    stack ["expr", added("term")]
  end
  step "+ enters the loop" do
    tape read: %w[1], rest: %w[+ 2]
    code src, at: "while peek"
    stack ["expr"]
  end
end
```
