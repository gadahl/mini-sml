package ast

import "core:fmt"


walk_and_print :: proc(root: Node) {
    walk(
        root,
        &Visitor {
            visit=proc(v: ^Visitor, node: Node_Ref) {
                print_tree(get_ref_base(node))
                fmt.println()
            },
            leave=proc(^Visitor, Node_Ref) {},
            data=nil,
        }
    )
}


walk_desugar :: proc(root: Node) {
    walk(
        root,
        &Visitor {
            visit=visit_desugar,
            leave=proc(^Visitor, Node_Ref) {},
            data=nil,
        }
    )
}

visit_desugar :: proc(visitor: ^Visitor, ref: Node_Ref) {

    node := get_ref_base(ref)
    new_node_maybe: Maybe(^Node) = nil

    #partial switch n in node.node_variant {
    
    case ^Decl:
        #partial switch x in n.decl_variant {
        case ^Fun_Decl: new_node_maybe = rewrite_fun(x)
        case: return
        }
    
    case ^Expr:
        #partial switch x in n.expr_variant {
        case ^Label_Expr:   new_node_maybe = rewrite_label(x)
        case ^Tuple_Expr:   new_node_maybe = rewrite_tuple_expr(x)
        case ^List_Expr:    // todo: `[a,b,c]` --> `a :: b :: c :: nil`
        case ^Infix_Expr:   // todo: rewrite as regular function application?
        case ^Andalso_Expr: // rewrite as `if` expr
        case ^Orelse_Expr:  // rewrite as `if` expr
        case ^If_Expr:      new_node_maybe = rewrite_if(x)
        case ^While_Expr:   new_node_maybe = rewrite_while(x)
        case ^Case_Expr:    new_node_maybe = rewrite_case(x)
        case ^Seq_Expr:     new_node_maybe = rewrite_seq(x)
        case: return
        }
    
    case ^Pattern: 
        #partial switch x in n.pattern_variant {
        case ^List_Pattern:  // todo: `[a,b,c]` --> `a :: b :: c :: nil`
        case ^Tuple_Pattern: new_node_maybe = rewrite_tuple_pattern(x)
        case ^Infix_Pattern: // todo: rewrite as regular constructor?
        case: return
        }

    case ^Type:
        #partial switch x in n.type_variant {
        case ^Tuple_Type: new_node_maybe = rewrite_tuple_type(x)
        case: return
        }
    case: return
    }

    // call recursively until no more rewrite can be done for this node
    new_node, has_node := new_node_maybe.(^Node); 
    if !has_node do return
    
    ok := replace_node_at_ref(ref, new_node)
    if !ok do panic(fmt.tprintf("tried to replace node with wrong node type --- ref: %v, new_node: %v", ref, new_node))

    visit_desugar(visitor, ref)
}

// `(a1, a2, ..., an)` --> `{1: a1, 2: a2, ..., n: an}`
rewrite_tuple_expr :: proc(tuple: ^Tuple_Expr) -> ^Record_Expr {
    fields := make([dynamic]^Expr_Field, len(tuple.elements))
    for e, i in tuple.elements {
        fields[i] = new_expr_field(fmt.tprintf("%d", i+1), e)
    }
    return new_record_expr(fields, tuple.base_node)
}

// `# lab` --> `fn {lab=$1, ...} --> $1`
rewrite_label :: proc(label: ^Label_Expr) -> ^Fn_Expr {
    fields := make([dynamic]^Pattern_Field, 1)
    fields[0] = new_pattern_field(label.label, new_ident_pattern("$1", Node{}))
    record_pattern := new_record_pattern(fields, true, fields[0])
    rules := make([dynamic]^Match_Rule, 1)
    rules[0] = new_match_rule(record_pattern, new_ident_expr("$1", Node{}))
    match := new_match(rules)
    fn := new_fn_expr(match)
    return fn
}

// `if c then e1 else e2` --> `case c of true => e1 | false => e2`
rewrite_if :: proc(if_expr: ^If_Expr) -> ^Case_Expr {
    rules := make([dynamic]^Match_Rule, 2)
    rules[0] = new_match_rule(new_ident_pattern("true", Node{}), if_expr.true_branch)
    rules[1] = new_match_rule(new_ident_pattern("false", Node{}), if_expr.false_branch)
    match := new_match(rules)
    case_expr := new_case_expr(if_expr.condition, match)
    return case_expr
}

// `while c do e` --> `let val rec $1 = fn () => if c then (e; $1 ()) else () in $1 () end`
rewrite_while :: proc(while_expr: ^While_Expr) -> ^Let_Expr {
    // $1 ()
    args1 := make([dynamic]^Expr, 1)
    args1[0] = new_empty_tuple_expr(Node{})
    appl1 := new_appl_expr(new_ident_expr("$1", Node{}), args1)

    // (e; _)
    exprs := make([dynamic]^Expr, 2)
    exprs[0] = while_expr.body
    exprs[1] = appl1
    pair := new_seq_expr(exprs, exprs[0].base_node)

    // if c then _ else ()
    if_expr := new_if_expr(while_expr.condition, pair, new_empty_tuple_expr(Node{}))

    // fn () => _
    rule := new_match_rule(new_empty_tuple_pattern(Node{}), if_expr)
    rules := make([dynamic]^Match_Rule, 1)
    rules[0] = rule
    match := new_match(rules)
    fn := new_fn_expr(match)

    // val rec $1 = _
    val_decl := new_val_decl(true, new_ident_pattern("$1", Node{}), fn, fn.base_node)
    decls := make([dynamic]^Decl, 1)
    decls[0] = val_decl
    seq_decl := new_scope(decls, val_decl.base_node)

    // $1 ()
    args2 := make([dynamic]^Expr, 1)
    args2[0] = new_empty_tuple_expr(Node{})
    appl2 := new_appl_expr(new_ident_expr("$1", Node{}), args2)

    // let _ in _ end
    let_expr := new_let_expr(seq_decl, appl2)
    return let_expr
}

// `case e of match` --> `(fn match) (e)`
rewrite_case :: proc(case_expr: ^Case_Expr) -> ^Appl_Expr {
    fn := new_fn_expr(case_expr.match)
    args := make([dynamic]^Expr, 1)
    args[0] = case_expr.expr
    appl := new_appl_expr(fn, args)
    return appl
}

// `(e1; ...; en; e)` --> `case e1 of (_) => ... => case en of (_) => e`
rewrite_seq :: proc(seq: ^Seq_Expr) -> ^Expr {

    inner_expr := seq.exprs[len(seq.exprs)-1]
    
    for i := len(seq.exprs)-2; i >= 0; i -= 1 {
        next_expr := seq.exprs[i]
        rules := make([dynamic]^Match_Rule, 1)
        rules[0] = new_match_rule(new_ident_pattern("$_", Node{}), inner_expr)
        match := new_match(rules)
        case_expr := new_case_expr(next_expr, match)
        inner_expr = case_expr
    }
    return inner_expr
}

// `(a1, a2, ..., an)` --> `{1: a1, 2: a2, ..., n: an}`
rewrite_tuple_pattern :: proc(tuple: ^Tuple_Pattern) -> ^Record_Pattern {
    fields := make([dynamic]^Pattern_Field, len(tuple.elements))
    for e, i in tuple.elements {
        fields[i] = new_pattern_field(fmt.tprintf("%d", i+1), e)
    }
    return new_record_pattern(fields, false, tuple.base_node)
}

// `a1 * a2 * ... * an` --> `{1: a1, 2: a2, ..., n: an}`
rewrite_tuple_type :: proc(tuple: ^Tuple_Type) -> ^Record_Type {
    fields := make([dynamic]^Type_Field, len(tuple.elements))
    for e, i in tuple.elements {
        fields[i] = new_type_field(fmt.tprintf("%d", i+1), e)
    }
    return new_record_type(fields, tuple.base_node)
}

/* 
`fun f a 1 = x 
    | f a b = y`
-->
`val rec f = fn $1 => fn $2 => 
    case ($1, $2) of 
        (a, 1) => x
    | (a, b) => y`
*/
rewrite_fun :: proc(fun_decl: ^Fun_Decl) -> ^Val_Decl {
    num_args := len(fun_decl.arms[0].args)
    if num_args == 1 do return rewrite_fun_1_arg(fun_decl)

    // ($1, $2)
    idents := make([dynamic]^Expr)
    for i in 0..<num_args {
        append(&idents, new_ident_expr(fmt.tprintf("$%d",i+1), Node{}))
    }
    tuple := new_tuple_expr(idents, idents[0].base_node)

    // (a, 1) => x | (a, b) => y
    rules := make([dynamic]^Match_Rule)
    for arm in fun_decl.arms {
        tuple_pattern := new_tuple_pattern(arm.args, arm.args[0])
        rule := new_match_rule(tuple_pattern, arm.expr)
        append(&rules, rule)
    }
    match := new_match(rules)

    // case _ of _ 
    case_expr := new_case_expr(tuple, match)

    // fn $1 => fn $2 => _
    inner_expr := &case_expr.base_expr
    for i := num_args-1; i >= 0; i -= 1 {
        id_pattern := new_ident_pattern(fmt.tprintf("$%d", i+1), Node{})
        rules := make([dynamic]^Match_Rule, 1)
        rules[0] = new_match_rule(id_pattern, inner_expr)
        fn_expr := new_fn_expr(new_match(rules))
        inner_expr = fn_expr
    }
    
    // val rec f = _
    ident := new_ident_pattern(fun_decl.arms[0].name, Node{})
    val_decl := new_val_decl(true, ident, inner_expr, Node{})
    return val_decl
}


/* 
`fun f 1 = k
    | f n = k'`
-->
`val rec f =
    fn 1 => x
     | n => y`
*/
rewrite_fun_1_arg :: proc(fun_decl: ^Fun_Decl) -> ^Val_Decl {

    // fn 1 => k | n => k'
    rules := make([dynamic]^Match_Rule)
    for arm in fun_decl.arms {
        rule := new_match_rule(arm.args[0], arm.expr)
        append(&rules, rule)
    }
    fn_expr := new_fn_expr(new_match(rules))
    
    // val rec f = _
    ident := new_ident_pattern(fun_decl.arms[0].name, Node{})
    val_decl := new_val_decl(true, ident, fn_expr, fun_decl.base_node)
    return val_decl
}