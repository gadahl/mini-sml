package ast

import "../env"
Env :: env.Env

Node :: struct {
    offset: int, // starting at 0
    line: int, // starting at 1
    node_variant: Any_Node, // mimics OOP-style polymorphism
    children: [dynamic]Node_Ref,
}
node_make_children :: proc(refs: ..Node_Ref) -> [dynamic]Node_Ref {
    children := make([dynamic]Node_Ref, len(refs))
    for r, i in refs {
        children[i] = r
    }
    return children
}

Any_Node :: union {
    ^Decl,
    ^Expr,
    ^Pattern,
    ^Type,
    ^Scope,
    ^Name,
    ^Expr_Field,
    ^Pattern_Field,
    ^Type_Field,
    ^Match,
    ^Match_Rule,
    ^Fun_Arm,
}

connect_node :: proc(base: ^Node, variant: Any_Node) {
    base.node_variant = variant
}
connect :: proc {
    connect_node,
    connect_decl,
    connect_expr,
    connect_pattern,
    connect_type,
}




Scope :: struct {
    using base_node: Node,
    decls: [dynamic]^Decl,
    env: ^Env, // maybe shouldn't be a pointer?
}
new_scope :: proc(decls: [dynamic]^Decl, base: Node) -> ^Scope {
    env := new(Env)
    env ^= Env { make(map[string]int), make(map[string]int), make(map[string]int), nil }
    
    scope := new(Scope)
    scope ^= Scope { decls=decls, env=env, base_node=base }
    scope.children = node_make_children()
    add_refs_from_node_slice(&scope.children, scope.decls[:])
    connect(&scope.base_node, scope)
    return scope
}

Name :: struct {
    using base_node: Node,
    name: string,
    is_symbolic: bool,
}
new_name :: proc(name: string, base: Node) -> ^Name {
    name_node := new(Name)
    name_node ^= Name { base_node=base, name=name }
    name_node.children = node_make_children()
    connect(&name_node.base_node, name_node)
    return name_node
}

Literal_Value :: union { i32, f32, string }

Match :: struct {
    using base_node: Node,
    rules: [dynamic]^Match_Rule,
}
new_match :: proc(rules: [dynamic]^Match_Rule) -> ^Match {
    match_node := new(Match)
    match_node ^= Match { rules=rules, base_node=rules[0].base_node }
    match_node.children = make([dynamic]Node_Ref, len(rules))
    for &r, i in rules {
        match_node.children[i] = &r
    }
    connect(&match_node.base_node, match_node)
    return match_node
}
Match_Rule :: struct {
    using base_node: Node,
    pattern: ^Pattern,
    expr: ^Expr,
}
new_match_rule :: proc(pattern: ^Pattern, expr: ^Expr) -> ^Match_Rule {
    rule := new(Match_Rule)
    rule ^= Match_Rule { base_node=pattern.base_node, pattern=pattern, expr=expr }
    rule.children = node_make_children(&rule.pattern, &rule.expr)
    connect(&rule.base_node, rule)
    return rule
}


get_base_node :: proc(variant: Any_Node) -> ^Node {
    switch n in variant {
    case ^Decl: return &n.base_node
    case ^Scope: return &n.base_node
    case ^Expr: return &n.base_node
    case ^Pattern: return &n.base_node
    case ^Type: return &n.base_node
    case ^Name: return &n.base_node
    case ^Expr_Field: return &n.base_node
    case ^Pattern_Field: return &n.base_node
    case ^Type_Field: return &n.base_node
    case ^Match: return &n.base_node
    case ^Match_Rule: return &n.base_node
    case ^Fun_Arm: return &n.base_node
    }
    return nil
}

replace_node_at_ref :: proc(ref: Node_Ref, new: ^Node) -> bool {
    switch r in ref {
    case ^^Expr:          if v, ok := new.node_variant.(^Expr);          ok { r^ = v; return true }
    case ^^Pattern:       if v, ok := new.node_variant.(^Pattern);       ok { r^ = v; return true }
    case ^^Decl:          if v, ok := new.node_variant.(^Decl);          ok { r^ = v; return true }
    case ^^Scope:         if v, ok := new.node_variant.(^Scope);         ok { r^ = v; return true }
    case ^^Type:          if v, ok := new.node_variant.(^Type);          ok { r^ = v; return true }
    case ^^Match:         if v, ok := new.node_variant.(^Match);         ok { r^ = v; return true }
    case ^^Fun_Arm:       if v, ok := new.node_variant.(^Fun_Arm);       ok { r^ = v; return true }
    case ^^Expr_Field:    if v, ok := new.node_variant.(^Expr_Field);    ok { r^ = v; return true }
    case ^^Pattern_Field: if v, ok := new.node_variant.(^Pattern_Field); ok { r^ = v; return true }
    case ^^Type_Field:    if v, ok := new.node_variant.(^Type_Field);    ok { r^ = v; return true }
    case ^^Match_Rule:    if v, ok := new.node_variant.(^Match_Rule);    ok { r^ = v; return true }
    }
    return false
}
