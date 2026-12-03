package ast

import "core:fmt"


walk_and_print :: proc(root: ^Node) {
    walk(
        root, 
        nil,
        proc(walker: ^Walker, node: ^Node) {
            print_tree(node^)
            fmt.println()
        },
    )
}


Infix_Scope :: map[string]Infix_Info

Infix_Info :: struct {
    name: string,
    snugness: int,
    is_right_assoc: bool,
}

walk_infix :: proc(root: ^Node) {
    scopes := make([dynamic]Infix_Scope)
    append(&scopes, make(Infix_Scope))

    walk(root, scopes, visit_infix, exit_infix)
}

visit_infix :: proc(walker: ^Walker, node: ^Node) {
    scopes := unwrap_data(walker, [dynamic]Infix_Scope)

    // if is_scope(node)
    if false {
        append(scopes, make(Infix_Scope))
    }

    if decl, valid := node.node_variant.(^Decl); valid {
        if infix_decl, valid := decl.decl_variant.(^Infix_Decl); valid {
            scope := &scopes[len(scopes)-1]
            for name in infix_decl.names {
                map_insert(scope, name, Infix_Info { name, infix_decl.snugness, infix_decl.is_right_assoc })
            }
            //fmt.printf("%#v\n\n", scopes)
        }
    }
    else if expr, valid := node.node_variant.(^Expr); valid {
        if infix_chain_expr, valid := expr.expr_variant.(^Infix_Chain_Expr); valid {
            rewrite_infix_chain(scopes, infix_chain_expr)
            node^ = infix_chain_expr.exprs[0].base_node
            
            delete(infix_chain_expr.exprs)
            delete(infix_chain_expr.operators)
            free(infix_chain_expr)
        }
    }
}

rewrite_infix_chain :: proc(scopes: ^[dynamic]Infix_Scope, chain: ^Infix_Chain_Expr) {
    infix_infos := make([dynamic]Infix_Info)
    defer delete(infix_infos)

    for name in chain.operators {
        found := false
        #reverse for scope in scopes {
            if name in scope {
                append(&infix_infos, scope[name])
                found = true
                break
            }
        }
        if !found do panic(fmt.tprintf("error: no operator `%s` exists in scope", name))
    }

    for len(chain.operators) > 0 {
        rewrite_snuggest_subchains(chain, &infix_infos)
    }
}

rewrite_snuggest_subchains :: proc(chain: ^Infix_Chain_Expr, infos: ^[dynamic]Infix_Info) {
    snuggest := 0
    for info in infos {
        if info.snugness > snuggest {
            snuggest = info.snugness
        }
    }

    start: int
    in_sequence := false
    is_right_assoc: bool

    for i := 0; i < len(infos); i += 1 {
        info := infos[i]
        if !in_sequence {
            if info.snugness == snuggest {
                start = i
                in_sequence = true
                is_right_assoc = info.is_right_assoc
            }
        }
        else {
            if info.snugness == snuggest {
                if info.is_right_assoc != is_right_assoc {
                    panic(fmt.tprintf(
                        "error: forbidden mixing of operators `%s` and `%s` with precedence %d", 
                        info.name, 
                        infos[i-1].name, 
                        snuggest,
                    ))
                }
            }
            else {
                in_sequence = false
                rewrite_subchain(chain, infos, start, i)
                i = start
            }
        }
    }
    
    if in_sequence {
        in_sequence = false
        rewrite_subchain(chain, infos, start, len(infos))
        print_tree(chain)
        fmt.println()
    }
}

rewrite_subchain :: proc(chain: ^Infix_Chain_Expr, infos: ^[dynamic]Infix_Info, lo, hi: int) {
    
    if infos[0].is_right_assoc {
        for j := hi-1; j >= lo; j -= 1 {
            left := chain.exprs[j]
            op := chain.operators[j]
            right := chain.exprs[j+1]
            infix := new_infix_expr(op, left, right)

            chain.exprs[j] = infix
        }

        remove_range(&chain.exprs, lo+1, hi+1)
    }
    else {
        for j := lo; j < hi; j += 1 {
            left := chain.exprs[j]
            op := chain.operators[j]
            right := chain.exprs[j+1]
            infix := new_infix_expr(op, left, right)

            
            fmt.println()
            fmt.printfln("------(%s)-INFIX-j=%d------", op, j)
            print_tree(infix)
            fmt.println("-------------------------")
            fmt.println()

            chain.exprs[j+1] = infix
        }

        remove_range(&chain.exprs, lo, hi)
    }
    
    remove_range(&chain.operators, lo, hi)
    remove_range(infos, lo, hi)
}




exit_infix :: proc(walker: ^Walker, node: ^Node) {
    // if is_scope(node)
    if false {
        scopes := unwrap_data(walker, [dynamic]Infix_Scope)

        scope := pop(scopes)
        delete(scope)
    }
}
