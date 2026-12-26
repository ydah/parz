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

empty = shift_reduce %w[a] do
  shift
  reduce "B -> ε"
  reduce "A -> a B"
  accept
end
figure("epsilon-trace", title: "Reducing a rule with an empty right side") { trace empty }
figure("epsilon-tree", title: "Syntax tree with an empty right side") { tree empty }

tokens = shift_reduce [[:NUM, "1"], "+", [:NUM, "2"]] do
  shift
  reduce "E -> NUM"
  shift
  shift
end
figure("token-trace", title: "Tokens with a kind") { trace tokens }
figure("token-forest", title: "Trees left on the stack") { tree tokens }
