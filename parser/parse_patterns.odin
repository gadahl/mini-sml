package parser

import "core:fmt"
import "../ast"


parse_pattern :: proc(parser: ^Parser) -> (out: ^ast.Pattern, out_err: ^ParseErr) {
    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }
    
    // <alpha_ident> (`:` TYPE)? (as PATTERN)? 
    //                            ^ TODO LATER
    // INFIX_PATTERN (`:` TYPE)?

    infix, err := parse_infix_pattern(parser)
    if err != nil do return nil, err

    if err := parse_keyword(parser, ":"); err == nil {
        // needs to have a type, otherwise invalid
        
        ty, err := parse_type(parser)
        if err != nil do return nil, err
        
        return ast.new_typed_pattern(infix, ty), nil
    }
    else {
        return infix, nil
    }
}

parse_infix_pattern :: proc(parser: ^Parser) -> (out: ^ast.Pattern, out_err: ^ParseErr) {
    return parse_cted_pattern(parser)
    // CONSTRUCTED_PATTERN (<sym_ident> CONSTRUCTED_PATTERN)*
}

parse_cted_pattern :: proc(parser: ^Parser) -> (out: ^ast.Pattern, out_err: ^ParseErr) {
    return parse_atomic_pattern(parser)
    // <alpha_ident> ATOMIC_PATTERN
    // ATOMIC_PATTERN
}

parse_atomic_pattern :: proc(parser: ^Parser) -> (out: ^ast.Pattern, out_err: ^ParseErr) {
    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }
    
    // <alpha_ident>
    // <literal>
    // `(` LIST_CONTENTS_PATTERN? `)`
    // `[` LIST_CONTENTS_PATTERN? `]`
    // `{` PATTERN_FIELDS? `...`? `}`
    
    if ident, err := parse_ident(parser, false); err == nil {
        return ast.new_ident_pattern(ident.name, ident.base_node), nil
    }
    if lit, node, err := parse_literal(parser); err == nil {
        return ast.new_literal_pattern(lit, node^), nil
        // NOTE: we need to avoid having just a literal pattern on the lhs of an assignment
    }
    if err := parse_keyword(parser, "("); err == nil {

        early_end_err := parse_keyword(parser, ")")
        if early_end_err == nil {
            return ast.new_tuple_pattern(make([dynamic]^ast.Pattern), ast.Node{}), nil
        }

        contents, contents_err := parse_nodes_with_sep(parser, ast.Pattern, parse_pattern, ",")
        if contents_err != nil do return nil, contents_err

        result: ^ast.Pattern
        if len(contents) == 1 {
            result = contents[0]
        }
        else {
            result = ast.new_tuple_pattern(contents, contents[0].base_node)
        }

        end_err := parse_keyword(parser, ")")
        if end_err != nil do return nil, end_err

        return result, nil
    }
    if err := parse_keyword(parser, "["); err == nil {

        early_end_err := parse_keyword(parser, "]")
        if early_end_err == nil {
            return ast.new_list_pattern(make([dynamic]^ast.Pattern), ast.Node{}), nil
        }

        contents, contents_err := parse_nodes_with_sep(parser, ast.Pattern, parse_pattern, ",")
        if contents_err != nil do return nil, contents_err

        list := ast.new_list_pattern(contents, contents[0].base_node)

        end_err := parse_keyword(parser, "]")
        if end_err != nil do return nil, end_err

        return list, nil
    }
    if err := parse_keyword(parser, "{"); err == nil {

        early_end_err := parse_keyword(parser, "}")
        if early_end_err == nil {
            return ast.new_record_pattern(make([dynamic]^ast.Pattern_Field), false, ast.Node{}), nil
        }

        contents, contents_err := parse_nodes_with_sep(parser, Maybe_Pattern_Field, parse_pattern_field_or_ellipsis, ",")
        if contents_err != nil do return nil, contents_err
        defer delete(contents)

        has_ellipsis := false

        fields := make([dynamic]^ast.Pattern_Field)

        for item, i in contents {
            switch field in item {
            case ^ast.Pattern_Field:
                append(&fields, field)
            case struct{}:
                if i == len(contents)-1 {
                    has_ellipsis = true
                }
                else {
                    delete(fields)
                    return nil, new_temp_err(parser, "Found `...` before last field in record pattern")
                }
            }
            
        }

        record := ast.new_record_pattern(fields, has_ellipsis, fields[0].base_node)

        end_err := parse_keyword(parser, "}")
        if end_err != nil do return nil, end_err

        return record, nil
    }
    return nil, new_temp_err(parser, fmt.tprintf("Expected atomic pattern, but could not parse any"));
}

Maybe_Pattern_Field :: union { ^ast.Pattern_Field, struct{} }

parse_pattern_field_or_ellipsis :: proc(parser: ^Parser) -> (out: ^Maybe_Pattern_Field, out_err: ^ParseErr) {
    maybe := new(Maybe_Pattern_Field)

    if parser.curr_token.type == .RESERVED_KEYWORD && parser.curr_token.text == "..." {
        parser_advance(parser)
        maybe^ = struct{}{}
        return maybe, nil
    }
    else {
        maybe^, out_err = parse_pattern_field(parser)
        return maybe, out_err
    }
}

parse_pattern_field :: proc(parser: ^Parser) -> (out: ^ast.Pattern_Field, out_err: ^ParseErr) {
    parser_mark(parser)
    defer { if out_err == nil { parser_pop(parser) } else { parser_rewind(parser) } }
    
    //   <alpha_ident> `=` PATTERN                 // standard field matching 
    //   <alpha_ident> (`:` TYPE)? (`as` PATTERN)  // layered (TODO)
    //   <alpha_ident> (`:` TYPE)?                 // `id` is transformed into `id = id` (TODO)

    label, label_err := parse_ident(parser, false)
    if label_err != nil do return nil, label_err

    name := label.name
    free(label)

    pattern: ^ast.Pattern

    eq_err := parse_keyword(parser, "=")
    if eq_err == nil {

        pattern_err: ^ParseErr
        pattern, pattern_err = parse_pattern(parser)
        if pattern_err != nil do return nil, pattern_err
    }
    else {
        pattern = ast.new_ident_pattern(name, ast.Node{})
    }
    
    return ast.new_pattern_field(name, pattern, pattern.base_node), nil
}
