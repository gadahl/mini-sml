package ast
import "core:fmt"
import str "core:strings"


print_tree :: proc(n: Node, indent: int = 0) {
    spaces, err := str.repeat(" ", indent*2, context.temp_allocator)

    switch v in n.node_variant {
    case ^Decl:
        switch d in v.decl_variant {
        case ^Bad_Decl:
            fmt.printfln("%s%T", spaces, d^)
        case ^Val_Decl:
            fmt.printfln("%sVal_Decl %s", spaces, d.is_rec ? "(recursive) " : "")
            fmt.printfln("%s  pattern=", spaces)
            print_tree(d.lhs, indent+2)
            fmt.printfln("%s  expr=", spaces)
            print_tree(d.rhs, indent+2)
        case ^Fun_Decl:
            print_fun_decl(d, indent)
        case ^Local_Decl:
            fmt.printfln("%s%T", spaces, d^)
        case ^Infix_Decl:
            fmt.printfln("%s%T (%s-assoc, snugness=%d)", 
                spaces, d^, d.is_right_assoc ? "R" : "L", d.snugness)
            fmt.printfln("%s  names=%v", spaces, d.names)
        case ^Empty_Decl:
            fmt.printfln("%s%T", spaces, d^)
        case ^Seq_Decl:
            print_arr_node("Seq_Decl", d.decls[:], indent)
        }
    
    case ^Expr:
        switch e in v.expr_variant {
        case ^Bad_Expr:
            fmt.printfln("%s%T", spaces, e^)
        case ^Literal_Expr:
            fmt.printfln("%s%T: `%v`", spaces, e^, e.value)
        case ^Ident_Expr:
            fmt.printfln("%s%T: `%s`", spaces, e^, e.name)
        case ^Label_Expr:
            fmt.printfln("%s%T: `%s`", spaces, e^, e.label)
        case ^List_Expr:
            print_arr_node("List_Expr", e.elements[:], indent)
        case ^Tuple_Expr:
            print_arr_node("Tuple_Expr", e.elements[:], indent)
        case ^Record_Expr:
            print_arr_node("Record_Expr", e.fields[:], indent)
        case ^Let_Expr:
            fmt.printfln("%s%T: ", spaces, e^)
            print_tree(e.locals, indent+1)
            fmt.printfln("%s  expr=", spaces)
            print_tree(e.result, indent+2)
        case ^Appl_Expr:
            fmt.printfln("%s%T: ", spaces, e^)
            fmt.printfln("%s  function=", spaces)
            print_tree(e.function, indent+2)
            print_arr_node("args", e.args[:], indent+1)
        case ^Infix_Chain_Expr:
            print_interleaved("Infix_Chain_Expr", e.exprs[:], e.operators[:], indent)
        case ^Infix_Expr:
            fmt.printfln("%s%T: ", spaces, e^)
            print_tree(e.left, indent+1)
            fmt.printfln("%s  (%s)", spaces, e.operator)
            print_tree(e.right, indent+1)
        case ^Typed_Expr:
            fmt.printfln("%s%T ", spaces, e^)
            fmt.printfln("%s  expr=", spaces)
            print_tree(e.expr, indent+2)
            fmt.printfln("%s  type=", spaces)
            print_tree(e.type, indent+2)
        case ^Andalso_Expr:
            fmt.printfln("%s%T ", spaces, e^)
            print_tree(e.left, indent+1)
            print_tree(e.right, indent+1)
        case ^Orelse_Expr:
            fmt.printfln("%s%T ", spaces, e^)
            print_tree(e.left, indent+1)
            print_tree(e.right, indent+1)
        case ^Handle_Expr:
            fmt.printfln("%s%T ", spaces, e^)
            fmt.printfln("%s  expr=", spaces)
            print_tree(e.expr, indent+2)
            print_arr_node("rules", e.match.rules[:], indent+1)
        case ^Raise_Expr:
            fmt.printfln("%s%T: ", spaces, e^)
            print_tree(e.raised, indent+1)
        case ^If_Expr:
            fmt.printfln("%s%T ", spaces, e^)
            fmt.printfln("%s  condition=", spaces)
            print_tree(e.condition, indent+2)
            fmt.printfln("%s  true_branch=", spaces)
            print_tree(e.true_branch, indent+2)
            fmt.printfln("%s  false_branch=", spaces)
            print_tree(e.false_branch, indent+2)
        case ^While_Expr:
            fmt.printfln("%s%T ", spaces, e^)
            fmt.printfln("%s  condition=", spaces)
            print_tree(e.condition, indent+2)
            fmt.printfln("%s  body=", spaces)
            print_tree(e.body, indent+2)
        case ^Case_Expr:
            fmt.printfln("%s%T ", spaces, e^)
            fmt.printfln("%s  pattern=", spaces)
            print_tree(e.pattern, indent+2)
            print_arr_node("rules", e.match.rules[:], indent+1)
        case ^Fn_Expr:
            print_arr_node("Fn_Expr: rules", e.match.rules[:], indent)
        case ^Seq_Expr:
            print_arr_node("Seq_Expr", e.exprs[:], indent)
        case:
            fmt.printfln("%s[undefined expr]", spaces)
        }

    case ^Pattern:
        switch p in v.pattern_variant {
        case ^Bad_Pattern:
            fmt.printfln("%s%T", spaces, p^)
        case ^Literal_Pattern:
            fmt.printfln("%sLiteral_Pattern: `%v`", spaces, p.value)
        case ^Ident_Pattern:
            fmt.printfln("%sIdent_Pattern: `%s`", spaces, p.name)
        case ^Typed_Pattern:
            fmt.printfln("%sTyped_Pattern ", spaces)
            fmt.printfln("%s  pattern=", spaces)
            print_tree(p.pattern, indent+2)
            fmt.printfln("%s  type=", spaces)
            print_tree(p.type, indent+2)
        case ^Wildcard_Pattern:
            fmt.printfln("%s%T", spaces, p^)
        case ^List_Pattern:
            print_arr_node("List_Pattern", p.elements[:], indent)
        case ^Tuple_Pattern:
            print_arr_node("Tuple_Pattern", p.elements[:], indent)
        case ^Record_Pattern:
            s := fmt.tprintf("Record_Pattern%s", p.has_ellipsis ? " (has ellipsis)" : "")
            print_arr_node(s, p.fields[:], indent)
        case ^Constructed_Pattern:
            fmt.printfln("%s%T: ", spaces, p^)
            fmt.printfln("%s  constructor=", spaces)
            print_tree(p.constructor, indent+2)
            print_arr_node("args", p.args[:], indent+1)
        case ^Infix_Pattern:
            fmt.printfln("%s%T: ", spaces, p^)
            print_tree(p.left, indent+1)
            fmt.printfln("%s  (%s)", spaces, p.operator)
            print_tree(p.right, indent+1)
        case ^Layered_Pattern:
            fmt.printfln("%s%T: [display unimplemented]", spaces, p^)
        case:
            fmt.printfln("%s%s", spaces, "[undefined pattern]")
        }

    case ^Type:
        switch t in v.type_variant {
        case ^Bad_Type:
            fmt.printfln("%s%T", spaces, t^)
        case ^Ident_Type:
            fmt.printfln("%sIdent_Type: `%s`", spaces, t.name)
        case ^Constructed_Type:
            print_arr_node("Constructed_Type", t.args[:], indent)
        case ^Record_Type:
            print_arr_node("Record_Type", t.fields[:], indent)
        case ^Tuple_Type:
            print_arr_node("Tuple_Type", t.components[:], indent)
        case ^Func_Type:
            fmt.printfln("%sFunc_Type: ", spaces)
            fmt.printfln("%s  domain=", spaces)
            print_tree(t.domain, indent+2)
            fmt.printfln("%s  codomain=", spaces)
            print_tree(t.codomain, indent+2)
        }
    
    case ^Node_List:
        print_arr_node("Node_List", v.elements[:], indent)
    case ^Name:
        fmt.printfln("%sName: `%s`, is_symbolic=%b", spaces, v.name, v.is_symbolic)
    case ^Expr_Field:
        fmt.printfln("%sExpr_Field: `%s`, expr=", spaces, v.label)
        print_tree(v.expr, indent+1)
    case ^Pattern_Field:
        fmt.printfln("%sPattern_Field: `%s`, type=", spaces, v.label)
        print_tree(v.pattern, indent+1)
    case ^Type_Field:
        fmt.printfln("%sType_Field: `%s`, type=", spaces, v.label)
        print_tree(v.type, indent+1)
    case ^Match:
        print_arr_node("Match", v.rules[:], indent)
    case ^Match_Rule:
        fmt.printfln("%sMatch_Rule", spaces)
        fmt.printfln("%s  pattern=", spaces)
        print_tree(v.pattern, indent+2)
        fmt.printfln("%s  expr=", spaces)
        print_tree(v.expr, indent+2)
    case ^Fun_Arm:
        fmt.printfln("%sFun_Arm", spaces)
        print_arr_node("args", v.args[:], indent+1)
        fmt.printfln("%s  expr=", spaces)
        print_tree(v.expr, indent+2)
    }
}


print_arr_node :: proc(name: string, nodes: $T/[]$E, indent: int = 0) {
    spaces, err := str.repeat(" ", indent*2, context.temp_allocator)

    fmt.printf("%s%s[%d] ", spaces, name, len(nodes))
    fmt.println("{")
    for n in nodes {
        print_tree(n, indent+1)
    }
    fmt.print(spaces)
    fmt.println("}")
}

print_interleaved :: proc(name: string, nodes: $T/[]$E, operators: []string, indent: int = 0) {
    spaces, err := str.repeat(" ", indent*2, context.temp_allocator)

    fmt.printf("%s%s[%d] ", spaces, name, len(nodes))
    fmt.println("{")

    print_tree(nodes[0], indent+1)
    for i in 1..<len(nodes) {
        fmt.printfln("%s  (%s)", spaces, operators[i-1])
        print_tree(nodes[i], indent+1)
    }
    fmt.print(spaces)
    fmt.println("}")
}

print_fun_decl :: proc(decl: ^Fun_Decl, indent: int = 0) {
    spaces, err := str.repeat(" ", indent*2, context.temp_allocator)

    fmt.printf("%sFun_Decl[%d] (name: `%s`) ", spaces, len(decl.arms), decl.arms[0].name)
    fmt.println("{")
    for n in decl.arms {
        print_fun_arm(n, indent+1)
    }
    fmt.print(spaces)
    fmt.println("}")
}

print_fun_arm :: proc(arm: ^Fun_Arm, indent: int = 0) {
    spaces, err := str.repeat(" ", indent*2, context.temp_allocator)

    fmt.printfln("%s%s", spaces, "Fun_Arm")
    print_arr_node("args", arm.args[:], indent+1)
    
    fmt.printfln("%s  expr=", spaces)
    print_tree(arm.expr, indent+2)
}

get_node_type_name :: proc(node: Node) -> string {
    switch n in node.node_variant {
    case ^Decl:
        switch d in n.decl_variant {
        case ^Bad_Decl: return "Bad_Decl"
        case ^Val_Decl: return "Val_Decl"
        case ^Fun_Decl: return "Fun_Decl"
        case ^Local_Decl: return "Local_Decl"
        case ^Infix_Decl: return "Infix_Decl"
        case ^Empty_Decl: return "Empty_Decl"
        case ^Seq_Decl: return "Seq_Decl"
        case: return "unknown Decl"
        }
    case ^Expr:
        switch e in n.expr_variant {
        case ^Bad_Expr: return "Bad_Expr"
        case ^Literal_Expr: return "Literal_Expr"
        case ^Ident_Expr: return "Ident_Expr"
        case ^Label_Expr: return "Label_Expr"
        case ^Tuple_Expr: return "Tuple_Expr"
        case ^List_Expr: return "List_Expr"
        case ^Record_Expr: return "Record_Expr"
        case ^Let_Expr: return "Let_Expr"
        case ^Appl_Expr: return "Appl_Expr"
        case ^Infix_Chain_Expr: return "Infix_Chain_Expr"
        case ^Infix_Expr: return "Infix_Expr"
        case ^Typed_Expr: return "Typed_Expr"
        case ^Andalso_Expr: return "Andalso_Expr"
        case ^Orelse_Expr: return "Orelse_Expr"
        case ^Handle_Expr: return "Handle_Expr"
        case ^Raise_Expr: return "Raise_Expr"
        case ^If_Expr: return "If_Expr"
        case ^While_Expr: return "While_Expr"
        case ^Case_Expr: return "Case_Expr"
        case ^Fn_Expr: return "Fn_Expr"
        case ^Seq_Expr: return "Seq_Expr"
        case: return "unknown Expr"
        }
    case ^Pattern:
        switch p in n.pattern_variant {
        case ^Bad_Pattern: return "Bad_Pattern"
        case ^Wildcard_Pattern: return "Wildcard_Pattern"
        case ^Literal_Pattern: return "Literal_Pattern"
        case ^Ident_Pattern: return "Ident_Pattern"
        case ^List_Pattern: return "List_Pattern"
        case ^Tuple_Pattern: return "Tuple_Pattern"
        case ^Record_Pattern: return "Record_Pattern"
        case ^Constructed_Pattern: return "Constructed_Pattern"
        case ^Infix_Pattern: return "Infix_Pattern"
        case ^Typed_Pattern: return "Typed_Pattern"
        case ^Layered_Pattern: return "Layered_Pattern"
        case: return "unknown Pattern"
        }
    case ^Type:
        switch t in n.type_variant {
        case ^Bad_Type: return "Bad_Type"
        case ^Ident_Type: return "Ident_Type"
        case ^Constructed_Type: return "Constructed_Type"
        case ^Record_Type: return "Record_Type"
        case ^Tuple_Type: return "Tuple_Type"
        case ^Func_Type: return "Func_Type"
        case: return "unknown Type"
        }
    case ^Node_List: return "Node_List"
    case ^Name: return "Name"
    case ^Expr_Field: return "Expr_Field"
    case ^Pattern_Field: return "Pattern_Field"
    case ^Type_Field: return "Type_Field"
    case ^Match: return "Match"
    case ^Match_Rule: return "Match_Rule"
    case ^Fun_Arm: return "Fun_Arm"
    case: return "unknown Node"
    }
}

print_node_code :: proc(n : Node) {
    fmt.println(code_from_ast(n))
}
code_from_ast :: proc(n: Node) -> string {
    b := str.builder_make()
    init_b := str.builder_init(&b)
    code_from_ast_with_builder(init_b, n, 0)
    return str.to_string(b)
}
code_from_ast_with_builder :: proc(b: ^str.Builder, n: Node, indent: int) {
    spaces, err := str.repeat(" ", indent*4, context.temp_allocator)

    switch v in n.node_variant {
    case ^Decl:
        switch d in v.decl_variant {
        case ^Bad_Decl:
            fmt.sbprint(b, "<Bad_Decl>")
        case ^Val_Decl:
            fmt.sbprint(b, "val ")
            if d.is_rec do fmt.sbprint(b, "rec ")
            code_from_ast_with_builder(b, d.lhs, indent)
            fmt.sbprint(b, " = ")
            code_from_ast_with_builder(b, d.rhs, indent)
        case ^Fun_Decl:
            if len(d.arms) == 1 {
                fmt.sbprint(b, "fun ")
                code_from_ast_with_builder(b, d.arms[0], indent+1)
            }
            else {
                code_from_array_node(b, "fun   ", d.arms[:], fmt.tprintf("\n%s   | ", spaces), "", indent+1)
            }
        case ^Local_Decl:
            fmt.sbprint(b, "local ")
            code_from_ast_with_builder(b, d.locals, indent+1)
            fmt.sbprintf(b, "%sin ", spaces)
            code_from_ast_with_builder(b, d.globals, indent+1)
            fmt.sbprintf(b, "%send", spaces)
        case ^Infix_Decl:
            fmt.sbprintf(b, "infix%s ", d.is_right_assoc ? "r" : "")
            if d.snugness != 0 do fmt.sbprintf(b, "%d ", d.snugness)
            for name in d.names {
                fmt.sbprintf(b, "%s ", name)
            }
        case ^Empty_Decl:
            fmt.sbprint(b, "<Empty_Decl>")
        case ^Seq_Decl:
            code_from_array_node(b, "", d.decls[:], fmt.tprintf(";\n%s", spaces), "", indent+1)
        }
    
    case ^Expr:
        switch e in v.expr_variant {
        case ^Bad_Expr:
            fmt.sbprint(b, "<Bad_Expr>")
        case ^Literal_Expr:
            #partial switch val in e.value {
            case string: fmt.sbprintf(b, "`%s`", e.value)
            case: fmt.sbprint(b, e.value)
            }
        case ^Ident_Expr:
            fmt.sbprint(b, e.name)
        case ^Label_Expr:
            fmt.sbprint(b, "#")
            fmt.sbprintf(b, "%s", e.label)
        case ^List_Expr:
            code_from_array_node(b, "[ ", e.elements[:], ", ", " ]", indent)
        case ^Tuple_Expr:
            code_from_array_node(b, "( ", e.elements[:], ", ", " )", indent)
        case ^Record_Expr:
            code_from_array_node(b, "{ ", e.fields[:], ", ", " }", indent)
        case ^Let_Expr:
            fmt.sbprint(b, "let ")
            code_from_ast_with_builder(b, e.locals, indent+1)
            fmt.sbprintf(b, "%sin ", spaces)
            code_from_ast_with_builder(b, e.result, indent+1)
            fmt.sbprintf(b, "%send", spaces)
        case ^Appl_Expr:
            code_from_ast_with_builder(b, e.function, indent)
            for arg in e.args {
                fmt.sbprint(b, " ")
                code_from_ast_with_builder(b, arg, indent)
            }
        case ^Infix_Chain_Expr:
            fmt.sbprint(b, "chain{ ")
            if len(e.exprs) > 0 {
                code_from_ast_with_builder(b, e.exprs[0], indent)
                for i in 0..<len(e.operators) {
                    fmt.sbprintf(b, " %s ", e.operators[i])
                    code_from_ast_with_builder(b, e.exprs[i+1], indent)
                }
            }
            fmt.sbprint(b, " }")
        case ^Infix_Expr:
            fmt.sbprint(b, "(")
            code_from_ast_with_builder(b, e.left, indent)
            fmt.sbprintf(b, " %s ", e.operator)
            code_from_ast_with_builder(b, e.right, indent)
            fmt.sbprint(b, ")")
        case ^Typed_Expr:
            code_from_ast_with_builder(b, e.expr, indent)
            fmt.sbprint(b, " : ")
            code_from_ast_with_builder(b, e.type, indent)
        case ^Andalso_Expr:
            code_from_ast_with_builder(b, e.left, indent)
            fmt.sbprint(b, " andalso ")
            code_from_ast_with_builder(b, e.right, indent)
        case ^Orelse_Expr:
            code_from_ast_with_builder(b, e.left, indent)
            fmt.sbprint(b, " orelse ")
            code_from_ast_with_builder(b, e.right, indent)
        case ^Handle_Expr:
            code_from_ast_with_builder(b, e.expr, indent)
            fmt.sbprint(b, " handle ")
            code_from_ast_with_builder(b, e.match, indent)
        case ^Raise_Expr:
            fmt.sbprint(b, "raise ")
            code_from_ast_with_builder(b, e.raised, indent)
        case ^If_Expr:
            fmt.sbprint(b, "if ")
            code_from_ast_with_builder(b, e.condition, indent+1)
            fmt.sbprintf(b, "\n%sthen\n%s    ", spaces, spaces)
            code_from_ast_with_builder(b, e.true_branch, indent+1)
            fmt.sbprintf(b, "\n%selse\n%s    ", spaces, spaces)
            code_from_ast_with_builder(b, e.false_branch, indent+1)
        case ^While_Expr:
            fmt.sbprint(b, "while ")
            code_from_ast_with_builder(b, e.condition, indent+1)
            fmt.sbprintf(b, "\n%sdo\n%s    ", spaces, spaces)
            code_from_ast_with_builder(b, e.body, indent+1)
        case ^Case_Expr:
            fmt.sbprint(b, "case ")
            code_from_ast_with_builder(b, e.pattern, indent+1)
            fmt.sbprintf(b, " of\n%s  ", spaces)
            code_from_ast_with_builder(b, e.match, indent+1)
        case ^Fn_Expr:
            fmt.sbprint(b, "(fn ")
            code_from_ast_with_builder(b, e.match, indent)
            fmt.sbprint(b, ")")
        case ^Seq_Expr:
            code_from_array_node(b, "", e.exprs[:], "; ", "", indent)
        case:
            fmt.sbprint(b, "[undefined expr]")
        }

    case ^Pattern:
        switch p in v.pattern_variant {
        case ^Bad_Pattern:
            fmt.sbprint(b, "<Bad_Pattern>")
        case ^Literal_Pattern:
            fmt.sbprint(b, p.value)
        case ^Ident_Pattern:
            fmt.sbprint(b, p.name)
        case ^Typed_Pattern:
            code_from_ast_with_builder(b, p.pattern, indent)
            fmt.sbprint(b, ": ")
            code_from_ast_with_builder(b, p.type, indent)
        case ^Wildcard_Pattern:
            fmt.sbprint(b, "_")
        case ^List_Pattern:
            code_from_array_node(b, "[ ", p.elements[:], ", ", " ]", indent+1)
        case ^Tuple_Pattern:
            code_from_array_node(b, "( ", p.elements[:], ", ", " )", indent+1)
        case ^Record_Pattern:
            end := p.has_ellipsis ? ", ... }" : " }"
            code_from_array_node(b, "{ ", p.fields[:], ", ", end, indent+1)
        case ^Constructed_Pattern:
            code_from_ast_with_builder(b, p.constructor, indent)
            code_from_array_node(b, " ", p.args[:], " ", "", indent)
        case ^Infix_Pattern:
            fmt.sbprint(b, "(")
            code_from_ast_with_builder(b, p.left, indent)
            fmt.sbprintf(b, " %s ", p.operator)
            code_from_ast_with_builder(b, p.right, indent)
            fmt.sbprint(b, ")")
        case ^Layered_Pattern:
            fmt.sbprint(b, "%s%T: [display unimplemented]", spaces, p^)
        case:
            fmt.sbprint(b, "%s%s", spaces, "[undefined pattern]")
        }

    case ^Type:
        switch t in v.type_variant {
        case ^Bad_Type:
            fmt.sbprint(b, "<Bad_Type>")
        case ^Ident_Type:
            fmt.sbprint(b, t.name)
        case ^Constructed_Type:
            code_from_array_node(b, "", t.args[:], " ", " ", indent)
            code_from_ast_with_builder(b, t.constructor, indent)
        case ^Record_Type:
            code_from_array_node(b, "{ ", t.fields[:], ", ", " }", indent+1)
        case ^Tuple_Type:
            code_from_array_node(b, "", t.components[:], " * ", "", indent+1)
        case ^Func_Type:
            code_from_ast_with_builder(b, t.domain, indent)
            fmt.sbprint(b, " -> ")
            code_from_ast_with_builder(b, t.codomain, indent)
        }
    
    case ^Node_List:
        code_from_array_node(b, "nodelist{", v.elements[:], ", ", "}", indent+1)
    case ^Name:
        fmt.sbprintf(b, "name{%s}", v.name)
    case ^Expr_Field:
        fmt.sbprintf(b, "%s=", v.label)
        code_from_ast_with_builder(b, v.expr, indent)
    case ^Pattern_Field:
        fmt.sbprintf(b, "%s=", v.label)
        code_from_ast_with_builder(b, v.pattern, indent)
    case ^Type_Field:
        fmt.sbprintf(b, "%s: ", v.label)
        code_from_ast_with_builder(b, v.type, indent)
    case ^Match:
        code_from_array_node(b, "", v.rules[:], fmt.tprintf("\n%s| ", spaces), "", indent)
    case ^Match_Rule:
        code_from_ast_with_builder(b, v.pattern, indent)
        fmt.sbprint(b, " => ")
        code_from_ast_with_builder(b, v.expr, indent)
    case ^Fun_Arm:
        fmt.sbprint(b, v.name)
        code_from_array_node(b, " ", v.args[:], " ", " = ", indent)
        code_from_ast_with_builder(b, v.expr, indent+1)
    case: fmt.sbprint(b, "[undefined node]")
    }
}

code_from_array_node :: proc(b: ^str.Builder, start: string, nodes: $T/[]$E, sep: string, end: string, indent: int) {
    spaces, err := str.repeat(" ", indent*4, context.temp_allocator)

    fmt.sbprint(b, start)
    if len(nodes) > 0 {
        code_from_ast_with_builder(b, nodes[0], indent+1)
        for field in nodes[1:] {
            fmt.sbprint(b, sep)
            code_from_ast_with_builder(b, field, indent+1)
        }
    }
    fmt.sbprint(b, end)
}
