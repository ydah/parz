# Shift-reduce parsing
#
# Only the actions are written. The stack, the remaining input, and the syntax tree follow from them.

tokens = [[:NUM, "1"], "+", [:NUM, "2"], "*", [:NUM, "3"]]

parse = shift_reduce tokens do
  shift
  reduce "F -> NUM"
  reduce "T -> F"
  reduce "E -> T"
  shift
  shift
  reduce "F -> NUM"
  reduce "T -> F"
  shift
  shift
  reduce "F -> NUM"
  reduce "T -> T * F"
  reduce "E -> E + T"
  accept
end

figure("lr-trace", title: "Parsing 1 + 2 * 3 with shift and reduce") { trace parse }
figure("lr-tree", title: "The parse tree of 1 + 2 * 3") { tree parse }

figure "lr-product", title: "The multiplication reduces before the addition" do
  trace parse, steps: 11..13
  tree parse, at: 12, label: "Stack after step 12"
end

# The grammar E -> E + E | E * E | NUM does not say which operator binds first.
figure "lr-conflict", title: "Conflicts of an ambiguous grammar" do
  table do
    header "State", "NUM", "+", "*", "$", "E"
    row "0", "s2", nil, nil, nil, "1"
    row "1", nil, "s3", "s4", "acc", nil
    row "5", nil, error("s3/r1"), error("s4/r1"), "r1", nil
  end
end
