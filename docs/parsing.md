# Shift and reduce

`shift_reduce(tokens) { ... }`

Write the actions of the parser in order. parz checks each one, and works out the stack, the remaining input, and the tree. Keep the result in a variable, and pass it to `trace` or `tree`.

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

figure("parse-trace", title: "Reading 1 + 2") { trace parse }
figure("parse-tree", title: "The finished tree") { tree parse }
```

## Actions

| Action | Effect |
| --- | --- |
| `shift` | Moves the next token to the stack |
| `reduce "E -> E + E"` | Replaces the right side, at the top of the stack, with the left side |
| `reduce "B -> ε"` | Adds the left side for a rule with an empty right side |
| `accept` | Ends the parse. One item must be left on the stack, and no input. |

You can use the arrow shown in the trace. For example, `reduce "E → E + E"` and `reduce "E -> E + E"` have the same effect.

You can stop before `accept`. `trace` then shows the actions so far, and `tree` draws every tree that is on the stack.

## Show part of a parse

Step 0 is the starting position. Each `shift`, `reduce`, or `accept` adds one step. Use the numbers in the trace to pick a step.

- `trace parse, steps: 4..6` shows rows 4 through 6 with their original numbers. Use `steps: 4` for a single row or `steps: 4...6` to leave out row 6.
- `tree parse, at: 5` draws the trees on the stack just after step 5. An empty stack displays `empty`.

In the example above, step 5 reduces `2` to `E`. Step 6 combines the three trees into one.

```ruby
figure "parse-sum", title: "Before the final reduction" do
  trace parse, steps: 4..6
  tree parse, at: 5, label: "Stack after step 5"
end
```

Use a nonempty range with both ends specified. All selected steps must exist. These options apply only to a `shift_reduce` result.

## Tokens with a kind

For a token written as `[kind, text]`, use the kind in the rule.

```ruby
sum = shift_reduce [[:NUM, "1"], "+", [:NUM, "20"]] do
  shift
  reduce "E -> NUM"
  shift
  shift
end

figure("parse-kinds", title: "Before reducing 20") { trace sum }
figure("parse-forest", title: "Three trees on the stack") { tree sum }
```
