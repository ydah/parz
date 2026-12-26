# Data structures
#
# A stack, a queue, a linked list, and a binary search tree, with what changes highlighted.

figure "stack-push", title: "Pushing 2" do
  step("Before") { stack ["E", "+"] }
  step("After") { stack ["E", "+", added("2")] }
end

figure("queue-ends", title: "One item leaves and one enters") { queue [removed("A"), "B", "C", added("D")] }
figure("list-unlink", title: "Removing B") { list ["A", removed("B"), "C"] }

figure "bst-insert", title: "After inserting 14" do
  tree ["8", ["3", ["1"], ["6"]], ["10", nil, added(["14"])]]
end
