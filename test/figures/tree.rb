figure("ast", title: "Syntax tree of 1 + 2 * 3") { tree ["+", "1", ["*", "2", "3"]] }
figure("bst", title: "Binary search tree after inserting 14") { tree ["8", ["3", ["1"], ["6"]], ["10", nil, added(["14"])]] }
figure("current-node", title: "Visiting the inner expression") do
  tree ["E", ["E", "1"], "+", current(["E", ["E", "2"], "*", ["E", "3"]])]
end
figure("wide-node", title: "A node wider than its children") do
  tree ["program", ["AssignmentExpression", ["x"], ["a", ["b", "1", "2", "3"]]], "eof"]
end
