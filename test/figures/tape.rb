figure "lexer-position", title: "After reading let" do
  tape read: "let", rest: " x = 1"
end

figure "parser-position", title: "The next token is 20" do
  tape read: [[:NUM, "1"], "+"], rest: [[:NUM, "20"], "*", [:NUM, "3"]]
end

figure "tape-done", title: "After reading everything" do
  tape read: "a\n\t", rest: ""
end

figure "tape-start", title: "Before reading anything" do
  tape read: "", rest: "if"
end

figure "tape-plain", title: "Input without a read position" do
  tape %w[let x =], label: "Tokens"
end
