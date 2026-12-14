package ast

Type :: struct {
    using base_node: Node, 
	type_variant: Any_Type,
}

Any_Type :: union #no_nil {
    ^Bad_Type,
    ^Ident_Type,
    ^Constructed_Type,
    ^Record_Type,
    ^Tuple_Type,
    ^Func_Type,
}

connect_type :: proc(base: ^Type, variant: Any_Type) {
    base.type_variant = variant
    connect_node(&base.base_node, base)
}


// Typeessions

Bad_Type :: struct {
	using base_type: Type,
}
new_bad_type :: proc(base: Node) -> ^Bad_Type {
    bad := new(Bad_Type)
    bad ^= { base_node=base }
    bad.children = node_make_children()
    connect(&bad.base_type, bad)
    return bad
}

Ident_Type :: struct {
    using base_type: Type,
    name: string,
}
new_ident_type :: proc(name: string, base: Node) -> ^Ident_Type {
    ident := new(Ident_Type)
    ident ^= Ident_Type { name=name, base_node=base }
    ident.children = node_make_children()
    connect(&ident.base_type, ident)
    return ident
}

Constructed_Type :: struct {
    using base_type: Type,
    constructor: ^Type,
    args: [dynamic]^Type,
}

Record_Type :: struct {
    using base_type: Type,
    fields: [dynamic]^Type_Field,
}
Type_Field :: struct {
    using base_node: Node,
    label: string,
    type: ^Type,
}

Tuple_Type :: struct {
    using base_type: Type,
    components: [dynamic]^Type,
}

Func_Type :: struct {
    using base_type: Type,
    domain: ^Type,
    codomain: ^Type,
}
new_func_type :: proc(domain: ^Type, codomain: ^Type) -> ^Func_Type {
    func := new(Func_Type)
    func ^= Func_Type { domain=domain, codomain=codomain, base_node=domain.base_node }
    func.children = node_make_children(&func.domain, &func.codomain)
    connect(&func.base_type, func)
    return func
}


get_base_type :: proc(variant: Any_Type) -> ^Type {
    switch t in variant {
    case ^Bad_Type: return &t.base_type
    case ^Ident_Type: return &t.base_type
    case ^Constructed_Type: return &t.base_type
    case ^Record_Type: return &t.base_type
    case ^Tuple_Type: return &t.base_type
    case ^Func_Type: return &t.base_type
    }
    return nil
}
