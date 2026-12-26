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

You can stop before `accept`. `trace` then shows the actions so far, and `tree` draws every tree that is on the stack.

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
