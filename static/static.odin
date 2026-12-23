package static

import "../ast"

do_analysis :: proc(root: ast.Node) {
    visitor := ast.Visitor {
        visit=visit_static,
        leave=proc(visitor: ^ast.Visitor, ref: ast.Node_Ref) {},
        data=nil
    }
    ast.walk(root, &visitor)
}

visit_static :: proc(visitor: ^ast.Visitor, ref: ast.Node_Ref) {
    switch node in ast.get_ref_base(ref).node_variant {
    case ^ast.Decl:
        switch x in node.decl_variant {
        case ^ast.Val_Decl:
        case ^ast.Local_Decl:
        case ^ast.Infix_Decl:
        case ^ast.Bad_Decl, ^ast.Fun_Decl, ^ast.Empty_Decl: unreachable()
        }
    case ^ast.Expr:
        switch x in node.expr_variant {
        case ^ast.Literal_Expr:
        case ^ast.Ident_Expr:
        case ^ast.Record_Expr:
        case ^ast.Let_Expr:
        case ^ast.Appl_Expr:
        case ^ast.Infix_Expr:
        case ^ast.Typed_Expr:
        case ^ast.Handle_Expr:
        case ^ast.Raise_Expr:
        case ^ast.Fn_Expr:
        case ^ast.Seq_Expr:
        case ^ast.Bad_Expr, ^ast.Label_Expr, ^ast.Tuple_Expr, ^ast.List_Expr, 
             ^ast.Infix_Chain_Expr, ^ast.Andalso_Expr, ^ast.Orelse_Expr, 
             ^ast.If_Expr, ^ast.While_Expr, ^ast.Case_Expr: unreachable()
        }
    case ^ast.Pattern:
        switch x in node.pattern_variant {
        case ^ast.Wildcard_Pattern:
        case ^ast.Literal_Pattern:
        case ^ast.Ident_Pattern:
        case ^ast.Record_Pattern:
        case ^ast.Constructed_Pattern:
        case ^ast.Infix_Pattern:
        case ^ast.Typed_Pattern:
        case ^ast.Layered_Pattern:
        case ^ast.Bad_Pattern, ^ast.List_Pattern, ^ast.Tuple_Pattern: unreachable()
        }
    case ^ast.Type:
        switch x in node.type_variant {
        case ^ast.Ident_Type:
        case ^ast.Constructed_Type:
        case ^ast.Record_Type:
        case ^ast.Func_Type:
        case ^ast.Bad_Type, ^ast.Tuple_Type: unreachable()
        }
    case ^ast.Scope:
    case ^ast.Expr_Field:
    case ^ast.Pattern_Field:
    case ^ast.Type_Field:
    case ^ast.Match:
    case ^ast.Match_Rule:
    case ^ast.Name, ^ast.Fun_Arm: unreachable()
    }
}




/*
switch node in ast.get_ref_base(ref).node_variant {
    case ^ast.Decl:
        switch x in node.decl_variant {
        case ^ast.Val_Decl:
        case ^ast.Local_Decl:
        case ^ast.Infix_Decl:
        case ^ast.Bad_Decl, ^ast.Fun_Decl, ^ast.Empty_Decl: unreachable()
        }
    case ^ast.Expr:
        switch x in node.expr_variant {
        case ^ast.Literal_Expr:
        case ^ast.Ident_Expr:
        case ^ast.Record_Expr:
        case ^ast.Let_Expr:
        case ^ast.Appl_Expr:
        case ^ast.Infix_Expr:
        case ^ast.Typed_Expr:
        case ^ast.Handle_Expr:
        case ^ast.Raise_Expr:
        case ^ast.Fn_Expr:
        case ^ast.Seq_Expr:
        case ^ast.Bad_Expr, ^ast.Label_Expr, ^ast.Tuple_Expr, ^ast.List_Expr, 
             ^ast.Infix_Chain_Expr, ^ast.Andalso_Expr, ^ast.Orelse_Expr, 
             ^ast.If_Expr, ^ast.While_Expr, ^ast.Case_Expr: unreachable()
        }
    case ^ast.Pattern:
        switch x in node.pattern_variant {
        case ^ast.Wildcard_Pattern:
        case ^ast.Literal_Pattern:
        case ^ast.Ident_Pattern:
        case ^ast.Record_Pattern:
        case ^ast.Constructed_Pattern:
        case ^ast.Infix_Pattern:
        case ^ast.Typed_Pattern:
        case ^ast.Layered_Pattern:
        case ^ast.Bad_Pattern, ^ast.List_Pattern, ^ast.Tuple_Pattern: unreachable()
        }
    case ^ast.Type:
        switch x in node.type_variant {
        case ^ast.Ident_Type:
        case ^ast.Constructed_Type:
        case ^ast.Record_Type:
        case ^ast.Func_Type:
        case ^ast.Bad_Type, ^ast.Tuple_Type: unreachable()
        }
    case ^ast.Scope:
    case ^ast.Expr_Field:
    case ^ast.Pattern_Field:
    case ^ast.Type_Field:
    case ^ast.Match:
    case ^ast.Match_Rule:
    case ^ast.Name, ^ast.Fun_Arm: unreachable()
    }
*/