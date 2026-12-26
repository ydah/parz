figure("push", title: "After pushing 2") { stack ["E", "+", added("2")] }
figure("enqueue", title: "After adding C") { queue ["A", "B", added("C")] }
figure("search", title: "First step of a binary search") { array [2, 3, 5, 7, 11], pointers: { lo: 0, mid: 2, hi: 4 } }
figure("unlink", title: "Removing B") { list ["A", removed("B"), "C"] }

figure "shift-steps", title: "Pushing 1" do
  step "Before reading 1" do
    tape rest: %w[1 + 2]
    stack []
  end
  step "After pushing 1" do
    tape read: %w[1], rest: %w[+ 2]
    stack [added("1")]
  end
end

figure "roles", title: "The five roles" do
  array [current("c"), done("d"), added("a"), removed("r"), error("e"), "n"]
end

figure "empty-parts", title: "Empty data structures" do
  stack []
  queue []
  array []
  list []
end

figure "crowded-pointers", title: "Pointers whose names would overlap" do
  array [1, 2, 3], pointers: { pivot: 0, right: 1, left: 0, last: 2 }
end

figure "token-parts", title: "Items with a kind" do
  stack [[:NUM, "1"], "+", [:IDENTIFIER, "x"]]
  queue [[:NUM, "1"], [:IDENTIFIER, "x"]]
  list [[:NUM, "1"], current("+")]
  array [[:NUM, "1"], "+"], pointers: { i: 0 }
end
