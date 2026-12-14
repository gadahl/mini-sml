package ast


Decl :: struct {
    using base_node: Node, // this is `base` or `super` in OOP
	decl_variant: Any_Decl,
}

Any_Decl :: union #no_nil {
    ^Bad_Decl,
    ^Val_Decl,
    ^Fun_Decl,
    ^Local_Decl,
    ^Infix_Decl,
    ^Empty_Decl,
    ^Seq_Decl,
}

connect_decl :: proc(base: ^Decl, variant: Any_Decl) {
    base.decl_variant = variant
    connect_node(&base.base_node, base)
}


// Declessions

Bad_Decl :: struct {
	using base_decl: Decl,
}
new_bad_decl :: proc(base: Node) -> ^Bad_Decl {
    bad_decl := new(Bad_Decl)
    bad_decl ^= Bad_Decl { base_node=base }
    bad_decl.children = node_make_children()
    connect(&bad_decl.base_decl, bad_decl)
    return bad_decl
}

Val_Decl :: struct {
    using base_decl: Decl,
    is_rec: bool,
    lhs: ^Pattern,
    rhs: ^Expr,
}
new_val_decl :: proc(is_rec: bool, lhs: ^Pattern, rhs: ^Expr, base: Node) -> ^Val_Decl {
    val_decl := new(Val_Decl)
    val_decl ^= Val_Decl { is_rec=is_rec, lhs=lhs, rhs=rhs, base_node=base }
    val_decl.children = node_make_children(&val_decl.lhs, &val_decl.rhs)
    connect(&val_decl.base_decl, val_decl)
    return val_decl
}

Fun_Decl :: struct {
    using base_decl: Decl,
    arms: [dynamic]^Fun_Arm,
}
new_fun_decl :: proc(arms: [dynamic]^Fun_Arm, base: Node) -> ^Fun_Decl {
    fun_decl := new(Fun_Decl)
    fun_decl ^= Fun_Decl { arms=arms, base_node=base }
    fun_decl.children = node_make_children()
    add_refs_from_node_slice(&fun_decl.children, fun_decl.arms[:])
    connect(&fun_decl.base_decl, fun_decl)
    return fun_decl
}
Fun_Arm :: struct{
    using base_node: Node,
    name: string,
    args: [dynamic]^Pattern,
    expr: ^Expr,
}
new_fun_arm :: proc(name: string, args: [dynamic]^Pattern, expr: ^Expr) -> ^Fun_Arm {
    fun_arm := new(Fun_Arm)
    fun_arm ^= Fun_Arm { name=name, args=args, expr=expr, base_node=expr.base_node }
    fun_arm.children = node_make_children()
    add_refs_from_node_slice(&fun_arm.children, fun_arm.args[:])
    append(&fun_arm.children, &fun_arm.expr)
    connect(&fun_arm.base_node, fun_arm)
    return fun_arm
}

Local_Decl :: struct {
    using base_decl: Decl,
    locals: ^Decl,
    globals: ^Decl,
}
new_local_decl :: proc(locals: ^Decl, globals: ^Decl, base: Node) -> ^Local_Decl {
    local_decl := new(Local_Decl)
    local_decl ^= Local_Decl { locals=locals, globals=globals, base_node=base }
    local_decl.children = node_make_children(&local_decl.locals, &local_decl.globals)
    connect(&local_decl.base_decl, local_decl)
    return local_decl
}

Infix_Decl :: struct {
    using base_decl: Decl,
    is_right_assoc: bool,
    snugness: int,
    names: [dynamic]string,
}
new_infix_decl :: proc(is_right_assoc: bool, snugness: int, names: [dynamic]string, base: Node) -> ^Infix_Decl {
    infix_decl := new(Infix_Decl)
    infix_decl ^= Infix_Decl { is_right_assoc=is_right_assoc, snugness=snugness, names=names, base_node=base }
    infix_decl.children = node_make_children()
    connect(&infix_decl.base_decl, infix_decl)
    return infix_decl
}

Empty_Decl :: struct {
    using base_decl: Decl,
}
new_empty_decl :: proc(base: Node) -> ^Empty_Decl {
    empty_decl := new(Empty_Decl)
    empty_decl ^= Empty_Decl { base_node=base }
    empty_decl.children = node_make_children()
    connect(&empty_decl.base_decl, empty_decl)
    return empty_decl
}

Seq_Decl :: struct {
    using base_decl: Decl,
    decls: [dynamic]^Decl,
}
new_seq_decl :: proc(decls: [dynamic]^Decl, base: Node) -> ^Seq_Decl {
    seq_decl := new(Seq_Decl)
    seq_decl ^= Seq_Decl { decls=decls, base_node=base }
    seq_decl.children = node_make_children()
    add_refs_from_node_slice(&seq_decl.children, seq_decl.decls[:])
    connect(&seq_decl.base_decl, seq_decl)
    return seq_decl
}


get_base_decl :: proc(variant: Any_Decl) -> ^Decl {
    switch d in variant {
    case ^Bad_Decl: return &d.base_decl
    case ^Val_Decl: return &d.base_decl
    case ^Fun_Decl: return &d.base_decl
    case ^Local_Decl: return &d.base_decl
    case ^Infix_Decl: return &d.base_decl
    case ^Empty_Decl: return &d.base_decl
    case ^Seq_Decl: return &d.base_decl
    }
    return nil
}
