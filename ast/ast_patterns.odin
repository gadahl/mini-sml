package ast


Pattern :: struct {
    using base_node: Node, // this is `base` or `super` in OOP
	pattern_variant: Any_Pattern,
}


Any_Pattern :: union {
    ^Bad_Pattern,
    ^Wildcard_Pattern,
    ^Literal_Pattern,
    ^Ident_Pattern,
    ^List_Pattern,
    ^Tuple_Pattern,
    ^Record_Pattern,
    ^Constructed_Pattern,
    ^Infix_Pattern,
    ^Typed_Pattern,
    ^Layered_Pattern,
}

connect_pattern :: proc(base: ^Pattern, variant: Any_Pattern) {
    base.pattern_variant = variant
    connect_node(&base.base_node, base)
}


// Patternessions

Bad_Pattern :: struct {
	using base_pattern: Pattern,
}
new_bad_pattern :: proc(base: Node) -> ^Bad_Pattern {
    bad := new(Bad_Pattern)
    bad ^= { base_node=base }
    connect(&bad.base_pattern, bad)
    return bad
}

Wildcard_Pattern :: struct {
	using base_pattern: Pattern,
}

Literal_Pattern :: struct {
	using base_pattern: Pattern,
	value: Literal_Value,
}
new_literal_pattern :: proc(value: Literal_Value, base: Node) -> ^Literal_Pattern {
    literal := new(Literal_Pattern)
    literal ^= { base_node=base, value=value }
    connect(&literal.base_pattern, literal)
    return literal
}

Ident_Pattern :: struct {
	using base_pattern: Pattern,
	name: string,
}
new_ident_pattern :: proc(name: string, base: Node) -> ^Ident_Pattern {
    ident := new(Ident_Pattern)
    ident ^= Ident_Pattern { name=name, base_node=base }
    connect(&ident.base_pattern, ident)
    return ident
}

List_Pattern :: struct {
	using base_pattern: Pattern,
	elements: [dynamic]^Pattern,
}
new_list_pattern :: proc(elements: [dynamic]^Pattern, base: Node) -> ^List_Pattern {
    list := new(List_Pattern)
    list ^= List_Pattern { elements=elements, base_node=base }
    connect(&list.base_pattern, list)
    return list
}

Tuple_Pattern :: struct {
    using base_pattern: Pattern,
    elements: [dynamic]^Pattern,
}
new_tuple_pattern :: proc(elements: [dynamic]^Pattern, base: Node) -> ^Tuple_Pattern {
    tuple := new(Tuple_Pattern)
    tuple ^= Tuple_Pattern { elements=elements, base_node=base }
    connect(&tuple.base_pattern, tuple)
    return tuple
}

Record_Pattern :: struct {
    using base_pattern: Pattern,
    fields: [dynamic]^Pattern_Field,
    has_ellipsis: bool,
}
new_record_pattern :: proc(fields: [dynamic]^Pattern_Field, has_ellipsis: bool, base: Node) -> ^Record_Pattern {
    record := new(Record_Pattern)
    record ^= Record_Pattern { fields=fields, has_ellipsis=has_ellipsis, base_node=base }
    connect(&record.base_pattern, record)
    return record
}
Pattern_Field :: struct {
    using base_node: Node,
    label: string,
    pattern: ^Pattern,
}
new_pattern_field :: proc(label: string, pattern: ^Pattern, base: Node) -> ^Pattern_Field {
    field := new(Pattern_Field)
    field ^= Pattern_Field { label=label, pattern=pattern, base_node=pattern.base_node }
    connect(&field.base_node, field)
    return field
}

Constructed_Pattern :: struct {
    using base_pattern: Pattern,
    constructor: ^Pattern,
    args: [dynamic]^Pattern,
}

Infix_Pattern :: struct {
    using base_pattern: Pattern,
    operator: string,
    left: ^Pattern,
    right: ^Pattern,
}

Typed_Pattern :: struct {
    using base_pattern: Pattern,
    pattern: ^Pattern,
    type: ^Type,
}
new_typed_pattern :: proc(pattern: ^Pattern, type: ^Type) -> ^Typed_Pattern {
    typed := new(Typed_Pattern)
    typed ^= Typed_Pattern { pattern=pattern, type=type, base_node=pattern.base_node }
    connect(&typed.base_pattern, typed)
    return typed
}

Layered_Pattern :: struct {
    using base_pattern: Pattern,
    name: string,
    type: ^Type,
    pattern: ^Pattern,
}