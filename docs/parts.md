# Parts

Use these commands inside [`figure`](files.md#figure) or [`step`](files.md#step). *Items* are a string or an array, as described in [Items](files.md#items). Every command also takes `label:`.

## tape

`tape(items)` or `tape(read:, rest:)`

Draws input. With `read:` and `rest:`, the part already read is gray, and the next item is highlighted.

```ruby
figure("tape", title: "The next token is 20") { tape read: %w[1 +], rest: %w[20 * 3] }
```

## stack

`stack(items)`

Write the items from bottom to top.

```ruby
figure("stack", title: "After pushing 2") { stack ["E", "+", added("2")] }
```

## queue

`queue(items)`

Write the items from the side where they leave.

```ruby
figure("queue", title: "After adding C") { queue ["A", "B", added("C")] }
```

## array

`array(items, pointers: {})`

`pointers:` maps names to indexes. Names at the same index are stacked.

```ruby
figure "array", title: "The first step of a binary search" do
  array [2, 3, 5, 7, 11], pointers: { lo: 0, mid: 2, hi: 4 }
end
```

## list

`list(items)`

```ruby
figure("list", title: "Removing B") { list ["A", removed("B"), "C"] }
```

## tree

`tree(source, at: nil)`

An array is a node, and its first element is the name of the node. Anything else is a token. Write `nil` for the empty side of a binary tree. `source` can also be the result of [`shift_reduce`](parsing.md).

For a shift-reduce parse, use [`at:`](parsing.md#show-part-of-a-parse) to draw the stack at a particular step.

```ruby
figure("tree", title: "The syntax tree of 1 + 2 * 3") { tree ["+", "1", ["*", "2", "3"]] }
figure("tree-binary", title: "After inserting 14") { tree ["8", ["3"], ["10", nil, added(["14"])]] }
```

## table

`table { header ...; row ... }`

Write `header` once, then a `row` with the same number of cells. Write `nil` for an empty cell.

```ruby
figure "table", title: "A conflict in a parse table" do
  table do
    header "State", "NUM", "+", "$"
    row "0", "s2", nil, nil
    row "4", nil, error("s3/r1"), "r1"
  end
end
```

## code

`code(source, at: nil)`

`at:` highlights a line. Give it a string that is on that line and no other. Text after `←` becomes a note next to the line.

```ruby
source = <<~CODE
  def term
    token = advance   ← always a number
    token.value
  end
CODE

figure("code", title: "Reading a number") { code source, at: "advance" }
```
