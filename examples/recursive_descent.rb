# Recursive descent
#
# The input, the current line, and the call stack at each step. Parts keep their places from one step to the next.

expr = <<~CODE
  def expr
    left = term
    while peek == "+"   ← repeats while + follows
      advance
      left = [:+, left, term]
    end
    left
  end
CODE

figure "descent-steps", title: "Reading 1 + 2 with recursive descent" do
  step "expr calls term" do
    tape rest: %w[1 + 2]
    code expr, at: "left = term"
    stack ["expr", added("term")]
  end
  step "term returns 1, and + enters the loop" do
    tape read: %w[1], rest: %w[+ 2]
    code expr, at: "while peek"
    stack ["expr", removed("term")]
  end
  step "expr calls term again for the right side" do
    tape read: %w[1 +], rest: %w[2]
    code expr, at: "[:+, left, term]"
    stack ["expr", added("term")]
  end
end

figure("descent-ast", title: "The syntax tree expr returns") { tree ["+", "1", "2"] }
