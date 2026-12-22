package compiler

import "core:fmt"
import "core:os"
import "../lexer"
import "../parser"
import "../ast"


main :: proc() {
	if len(os.args) < 2 {
		fmt.eprintfln("Usage: %s <filepath>", os.args[0])
		os.exit(1)
	}

	filepath := os.args[1]

	data, err := os.read_entire_file_from_path(filepath, context.allocator)
	if err != nil {
		fmt.eprintfln("Error reading '%s': %v", filepath, err)
		os.exit(1)
	}
	defer delete(data, context.allocator)

	content := string(data)
	compile(content)
}


compile :: proc(script: string) {
    tokens := lexer.tokenize(script)
    defer delete_tokens(tokens)
    
    tree, err := parser.parse_program(tokens[:])
    if err != nil {
        fmt.eprintln("parse error ---", err.message)
        return
    }

    ast.walk_infix(&tree.base_decl)
    ast.walk_desugar(&tree.base_decl)

    fmt.println("-------- result in tree form --------")
    ast.print_tree(tree.base_node)
    fmt.println()
    fmt.println("-------- result in text form --------")
    ast.print_node_code(tree.base_node)
    fmt.println()
}


delete_tokens :: proc(tokens: [dynamic]lexer.Token) {
    for token in tokens {
        delete(token.text)
    }
    delete(tokens)
}