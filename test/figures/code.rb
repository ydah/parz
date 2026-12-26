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
