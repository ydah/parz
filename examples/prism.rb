# Syntax trees from Prism
#
# Any tree of arrays can be drawn. This one comes from Prism, the parser that Ruby uses.

require "prism"

def ast(node)
  case node
  when Prism::ProgramNode then ast(node.statements.body.first)
  when Prism::LocalVariableWriteNode then ["=", node.name, ast(node.value)]
  when Prism::CallNode then [node.name, ast(node.receiver), *node.arguments.arguments.map { ast(it) }]
  else node.slice
  end
end

source = "x = 1 + 2 * 3"
root = ast(Prism.parse(source).value)

figure("prism-ast", title: "The syntax tree of #{source}") { tree root }
