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


walk_desugar :: proc(root: ^Node) {
    walk(root, nil, visit_desugar)
}

visit_desugar :: proc(walker: ^Walker, node: ^Node) {

    #partial switch n in node.node_variant {
    
    case ^Decl:
        #partial switch x in n.decl_variant {
        case ^Fun_Decl: 
            /* 
            `fun f a 1 = x 
              | f a b = y`
            -->
            `val rec f = fn $1 => fn $2 => 
                case ($1, $2) of 
                  (a, 1) => x
                | (a, b) => y`
            */
        case: return
        }
    
    case ^Expr:
        #partial switch x in n.expr_variant {
        case ^Label_Expr: // `# lab` --> `fn {lab=$1, ...} => $1`
        case ^Tuple_Expr: // `(a1, a2, ..., an)` --> `{1: a1, 2: a2, ..., n: an}`
        case ^List_Expr: // todo: `[a,b,c]` --> `a :: b :: c :: nil`
        case ^Infix_Expr: // todo: rewrite as regular function application?
        case ^Andalso_Expr: // rewrite as `if` expr
        case ^Orelse_Expr: // rewrite as `if` expr
        case ^If_Expr: // `if c then e1 else e2` => `case c of true => e1 | false => e2`
        case ^While_Expr: // `while c do e` => `let val rec $1 = fn () => if c then (e; $1 ()) else () in $1 () end`
        case ^Case_Expr: // `case e of match` --> `(fn match) (e)`
        case ^Seq_Expr: // `(e1; ...; en; e)` --> `case e1 of (_) => ... => case en of (_) => e`
        case: return
        }
    
    case ^Pattern: 
        #partial switch x in n.pattern_variant {
        case ^List_Pattern: // todo: `[a,b,c]` --> `a :: b :: c :: nil`
        case ^Tuple_Pattern: // `(a1, a2, ..., an)` --> `{1: a1, 2: a2, ..., n: an}`
        case ^Infix_Pattern: // todo: rewrite as regular constructor?
        case: return
        }

    case ^Type:
        #partial switch x in n.type_variant {
        case ^Tuple_Type: // `a1 * a2 * ... * an` --> `{1: a1, 2: a2, ..., n: an}`
        case: return
        }
    case: return
    }

    // call recursively until no more rewrite can be done for this node
    // requires `node` to refer to the new node after replacement
    visit_desugar(walker, node)
}
