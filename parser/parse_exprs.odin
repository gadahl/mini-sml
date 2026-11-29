package parser

import "core:fmt"
import str "core:strings"
import "../ast"


parse_nodes_with_sep :: proc(
        parser: ^Parser, 
        $T: typeid, 
        parse_t: proc(^Parser)->(^T, ^ParseErr), 
        sep: string
) -> (out: [dynamic]^T, out_err: ^ParseErr) {

    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }
    
    // T (sep T)*

    first, err := parse_t(parser)
    if err != nil do return nil, err

    t_list := make([dynamic]^T)
    append(&t_list, first)
    
    err = nil
    for {
        done := parse_keyword(parser, sep)
        if done != nil do break

        t: ^T
        t, err = parse_t(parser)
        if err != nil do break
        append(&t_list, t)
    }
    if err != nil {
        // TODO: delete stuff inside the list
        delete(t_list)
        return nil, err
    }
    
    return t_list, nil
}

parse_expr :: proc(parser: ^Parser) -> (out: ^ast.Expr, out_err: ^ParseErr) {
    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }

    // HANDLED_EXPR
    // `raise` EXPR
    // `if` EXPR `then` EXPR `else` EXPR
    // `while` EXPR `do` EXPR
    // `case` EXPR `of` MATCH
    // `fn` MATCH
    
    if err := parse_keyword(parser, "raise"); err == nil {
        return nil, new_temp_err(parser, "`raise` expr not implemented")
    }
    if err := parse_keyword(parser, "if"); err == nil {
        cond_expr, cond_err := parse_expr(parser)
        if cond_err != nil do return nil, cond_err

        if err := parse_keyword(parser, "then"); err != nil {
            return nil, err
        }

        true_expr, true_err := parse_expr(parser)
        if true_err != nil do return nil, true_err

        if err := parse_keyword(parser, "else"); err != nil {
            return nil, err
        }

        false_expr, false_err := parse_expr(parser)
        if false_err != nil do return nil, false_err

        return ast.new_if_expr(cond_expr, true_expr, false_expr), nil
    }
    if err := parse_keyword(parser, "while"); err == nil {
        cond_expr, cond_err := parse_expr(parser)
        if cond_err != nil do return nil, cond_err

        if err := parse_keyword(parser, "do"); err != nil {
            return nil, err
        }

        body, body_err := parse_expr(parser)
        if body_err != nil do return nil, body_err

        return ast.new_while_expr(cond_expr, body), nil
    }
    if err := parse_keyword(parser, "case"); err == nil {
        pattern, pattern_err := parse_pattern(parser)
        if pattern_err != nil do return nil, pattern_err

        if err := parse_keyword(parser, "of"); err != nil {
            return nil, err
        }

        match, match_err := parse_match(parser)
        if match_err != nil do return nil, match_err

        return ast.new_case_expr(pattern, match), nil
    }
    if err := parse_keyword(parser, "fn"); err == nil {
        match, match_err := parse_match(parser)
        if match_err != nil do return nil, match_err

        return ast.new_fn_expr(match), nil
    }

    return parse_handled_expr(parser)
}

parse_handled_expr :: proc(parser: ^Parser) -> (out: ^ast.Expr, out_err: ^ParseErr) {
    return parse_orelse_expr(parser)
}

parse_orelse_expr :: proc(parser: ^Parser) -> (out: ^ast.Expr, out_err: ^ParseErr) {
    return parse_andalso_expr(parser)
}

parse_andalso_expr :: proc(parser: ^Parser) -> (out: ^ast.Expr, out_err: ^ParseErr) {
    return parse_typed_expr(parser)
}

parse_typed_expr :: proc(parser: ^Parser) -> (out: ^ast.Expr, out_err: ^ParseErr) {
    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }
    
    // INFIX_EXPR (`:` TYPE)?

    infix, err := parse_infix_expr(parser)
    if err != nil {
        return nil, err
    }

    if err := parse_keyword(parser, ":"); err == nil {
        // needs to have a type, otherwise invalid
        
        ty, err := parse_type(parser)
        if err != nil {
            return nil, err
        }
        return ast.new_typed_expr(infix, ty), nil
    }
    else {
        return infix, nil
    }
}

parse_infix_expr :: proc(parser: ^Parser) -> (out: ^ast.Expr, out_err: ^ParseErr) {
    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }

    // APPL_EXPR (<sym_ident> APPL_EXPR)*
    
    first_appl, appl_err := parse_appl_expr(parser)
    if appl_err != nil do return nil, appl_err
    
    is_solo := true
    ops: [dynamic]string
    exprs: [dynamic]^ast.Expr

    for {   
        op, op_err := parse_ident(parser, true)
        if op_err != nil do break;
        
        appl, appl_err := parse_appl_expr(parser)
        if appl_err != nil {
            appl = ast.new_bad_expr(ast.Node{}) // TODO: store error here
            fmt.println(appl_err.message)
        }

        if is_solo {
            // this is the first time we know that we have an operator and two exprs
            is_solo = false
            ops = make([dynamic]string)
            exprs = make([dynamic]^ast.Expr)
            append(&exprs, first_appl)
        }
        append(&ops, str.clone(op.name))
        append(&exprs, appl)
    }

    if is_solo do return first_appl,                           nil
    else       do return ast.new_infix_chain_expr(ops, exprs), nil
}

parse_appl_expr :: proc(parser: ^Parser) -> (out: ^ast.Expr, out_err: ^ParseErr) {
    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }
    
    // ATOMIC_EXPR+
    
    first_atom, atom_err := parse_atomic_expr(parser)
    if atom_err != nil do return nil, atom_err

    is_solo := true
    exprs: [dynamic]^ast.Expr

    for {
        atom, atom_err := parse_atomic_expr(parser)
        if atom_err != nil do break;
        
        if is_solo {
            is_solo = false
            exprs = make([dynamic]^ast.Expr)
        }
        append(&exprs, atom)
    }

    if is_solo do return first_atom, nil

    return ast.new_appl_expr(first_atom, exprs), nil
}

parse_atomic_expr :: proc(parser: ^Parser) -> (out: ^ast.Expr, out_err: ^ParseErr) {
    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }
    
    // <literal> 
    // <alpha_ident>
    // `(` PAREN_CONTENTS? `)`
    // `[` LIST_CONTENTS? `]`
    // `{` RECORD_FIELDS? `}`
    // `#` <alpha_ident>
    // `let` DECLS `in` EXPR `end`

    
    if ident, err := parse_ident(parser, false); err == nil {
        return ast.new_ident_expr(ident.name, ident.base_node), nil
    }
    if lit, node, err := parse_literal(parser); err == nil {
        return ast.new_literal_expr(lit, node^), nil
    }
    if err := parse_keyword(parser, "("); err == nil {

        early_end_err := parse_keyword(parser, ")")
        if early_end_err == nil {
            return ast.new_tuple_expr(make([dynamic]^ast.Expr), ast.Node{}), nil
        }

        contents, contents_err := parse_nodes_with_sep(parser, ast.Expr, parse_expr, ",")
        if contents_err != nil do return nil, contents_err

        result: ^ast.Expr
        if len(contents) == 1 {
            result = contents[0]
        }
        else {
            result = ast.new_tuple_expr(contents, contents[0].base_node)
        }

        end_err := parse_keyword(parser, ")")
        if end_err != nil do return nil, end_err

        return result, nil
    }
    if err := parse_keyword(parser, "["); err == nil {

        early_end_err := parse_keyword(parser, "]")
        if early_end_err == nil {
            return ast.new_list_expr(make([dynamic]^ast.Expr), ast.Node{}), nil
        }

        contents, contents_err := parse_nodes_with_sep(parser, ast.Expr, parse_expr, ",")
        if contents_err != nil do return nil, contents_err

        list := ast.new_list_expr(contents, contents[0].base_node)

        end_err := parse_keyword(parser, "]")
        if end_err != nil do return nil, end_err

        return list, nil
    }
    if err := parse_keyword(parser, "{"); err == nil {

        early_end_err := parse_keyword(parser, "}")
        if early_end_err == nil {
            return ast.new_record_expr(make([dynamic]^ast.Expr_Field), ast.Node{}), nil
        }

        contents, contents_err := parse_nodes_with_sep(parser, ast.Expr_Field, parse_expr_field, ",")
        if contents_err != nil do return nil, contents_err

        record := ast.new_record_expr(contents, contents[0].base_node)

        end_err := parse_keyword(parser, "}")
        if end_err != nil do return nil, end_err

        return record, nil
    }
    if err := parse_keyword(parser, "#"); err == nil {
        ident, ident_err := parse_ident(parser, false)
        if ident_err != nil do return nil, ident_err

        return ast.new_label_expr(str.clone(ident.name), ident.base_node), nil
    }
    if err := parse_keyword(parser, "let"); err == nil {
        // let <decls> in <exprs> end
        
        decls, decls_err := parse_decls(parser)
        if decls_err != nil do return nil, decls_err
        
        in_err := parse_keyword(parser, "in")
        if in_err != nil do return nil, in_err
        
        // TODO: should parse multiple exprs separated by `;`
        expr, expr_err := parse_expr(parser)
        if expr_err != nil do return nil, expr_err
        
        end_err := parse_keyword(parser, "end")
        if end_err != nil do return nil, end_err

        return ast.new_let_expr(decls, expr), nil
    }
    return nil, new_temp_err(parser, fmt.tprintf("Expected atomic expression, but could not parse any"))
}

parse_expr_field :: proc(parser: ^Parser) -> (out: ^ast.Expr_Field, out_err: ^ParseErr) {
    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }
    
    // <alpha_ident> `=` EXPR

    label, label_err := parse_ident(parser, false)
    if label_err != nil do return nil, label_err

    name := label.name
    free(label)

    eq_err := parse_keyword(parser, "=")
    if eq_err != nil do return nil, eq_err
    
    expr, expr_err := parse_expr(parser)
    if expr_err != nil do return nil, expr_err

    return ast.new_expr_field(name, expr), nil
}