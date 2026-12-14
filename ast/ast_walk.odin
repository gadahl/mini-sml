package ast

import "base:runtime"
import "core:fmt"


Walker :: struct {
    frames: [dynamic]Frame
}
new_walker :: proc() -> ^Walker {
    frames := make([dynamic]Frame)

    walker := new(Walker)
    walker ^= { frames }
    return walker;
}
free_walker :: proc(walker: ^Walker) {
    for frame in walker.frames {
        delete_ast_frame(frame)
    }
    delete(walker.frames)
    free(walker)
}
walker_get_top_frame :: proc(walker: ^Walker) -> ^Frame {
    return &walker.frames[len(walker.frames)-1]
}

Frame :: struct {
    children: [dynamic]Node_Ref,
    index: int,
}
make_ast_frame :: proc() -> Frame {
    return Frame { 
        children=make([dynamic]Node_Ref),
        index=0,
    }
}
delete_ast_frame :: proc(frame: Frame) {
    delete(frame.children)
}
frame_get_curr_node :: proc(frame: ^Frame) -> Node_Ref {
    return frame.children[frame.index]
}


unwrap_data :: proc(visitor: ^Visitor, $T: typeid, loc: runtime.Source_Code_Location = #caller_location) -> ^T {
    if visitor.data.id != T {
        panic(fmt.tprintf("expected `%v`, got `%v`", typeid_of(T), visitor.data.id), loc)
    }
    return cast(^T)visitor.data.data
}


Visitor :: struct {
    visit: proc(^Visitor, Node_Ref),
    leave: proc(^Visitor, Node_Ref),
    data: any,
}


walk :: proc(root: Node, visitor: ^Visitor) {

    root_frame := make_ast_frame()
    root_frame.children = root.children
    
    walker := new_walker()
    defer free_walker(walker)
    append(&walker.frames, root_frame)

    for {

        curr_frame := walker_get_top_frame(walker)

        // expand this node and go deeper
        if curr_frame.index < len(curr_frame.children) {
            curr_ref := frame_get_curr_node(curr_frame)

            #partial switch v in curr_ref {
            case ^^Expr:
            } 
            
            visitor->visit(curr_ref)
            
            append(&walker.frames, make_ast_frame())
            new_frame := walker_get_top_frame(walker)
            new_frame.children = get_ref_base(curr_ref).children

            //fmt.println("Children of", get_node_type_name(get_ref_base(curr_ref)), "\t", get_ref_base(curr_ref).children)
            for c in new_frame.children {
                #partial switch v in c {
                case ^^Expr: 
                }
            }
        }
        else {
            // no children left to traverse, finish up
            pop(&walker.frames)
            if len(walker.frames) == 0 do break
            
            parent_frame := walker_get_top_frame(walker)

            curr_ref := frame_get_curr_node(parent_frame)
            
            //fmt.println("exit", parent_frame.index+1, "/", len(parent_frame.children))
            visitor->leave(curr_ref)

            parent_frame.index += 1
        }
    }
}


Node_Ref :: union #no_nil {
    ^^Expr,
    ^^Pattern,
    ^^Decl,
    ^^Type,
    ^^Match,
    ^^Fun_Arm,
    ^^Expr_Field,
    ^^Pattern_Field,
    ^^Type_Field,
    ^^Match_Rule,
}


add_children2 :: proc(list: ^[dynamic]Node_Ref, n: ^Node) {
    switch v in n.node_variant {
    case ^Decl:
        switch d in v.decl_variant {
        case ^Bad_Decl: // none
        case ^Val_Decl:
            add_single_child(list, &d.lhs, d.lhs)
            add_single_child(list, &d.rhs, d.rhs)
        case ^Fun_Decl:
            add_node_list(list, d.arms[:])
        case ^Local_Decl:
            add_single_child(list, &d.locals, d.locals)
            add_single_child(list, &d.globals, d.globals)
        case ^Infix_Decl: // none
        case ^Empty_Decl: // none
        case ^Seq_Decl:
            add_node_list(list, d.decls[:])
        }
    
    case ^Expr:
        switch e in v.expr_variant {
        case ^Bad_Expr: // none
        case ^Literal_Expr: // none
        case ^Ident_Expr: // none
        case ^Label_Expr: // none
        case ^List_Expr:
            add_node_list(list, e.elements[:])
        case ^Tuple_Expr:
            add_node_list(list, e.elements[:])
        case ^Record_Expr:
            add_node_list(list, e.fields[:])
        case ^Let_Expr:
            add_single_child(list, &e.locals, e.locals)
            add_single_child(list, &e.result, e.result)
        case ^Appl_Expr:
            add_single_child(list, &e.function, e.function)
            add_node_list(list, e.args[:])
        case ^Infix_Chain_Expr:
            add_node_list(list, e.exprs[:])
        case ^Infix_Expr:
            add_single_child(list, &e.left, e.left)
            add_single_child(list, &e.right, e.right)
        case ^Typed_Expr:
            add_single_child(list, &e.expr, e.expr)
            add_single_child(list, &e.type, e.type)
        case ^Andalso_Expr:
            add_single_child(list, &e.left, e.left)
            add_single_child(list, &e.right, e.right)
        case ^Orelse_Expr:
            add_single_child(list, &e.left, e.left)
            add_single_child(list, &e.right, e.right)
        case ^Handle_Expr:
            add_single_child(list, &e.expr, e.expr)
            add_single_child(list, &e.match, e.match)
        case ^Raise_Expr:
            add_single_child(list, &e.raised, e.raised)
        case ^If_Expr:
            add_single_child(list, &e.condition, e.condition)
            add_single_child(list, &e.true_branch, e.true_branch)
            add_single_child(list, &e.false_branch, e.false_branch)
        case ^While_Expr:
            add_single_child(list, &e.condition, e.condition)
            add_single_child(list, &e.body, e.body)
        case ^Case_Expr:
            add_single_child(list, &e.pattern, e.pattern)
            add_single_child(list, &e.match, e.match)
        case ^Fn_Expr:
            add_single_child(list, &e.match, e.match)
        case ^Seq_Expr:
            add_node_list(list, e.exprs[:])
        case:
        }

    case ^Pattern:
        #partial switch p in v.pattern_variant {
        case ^Bad_Pattern: // none
        case ^Literal_Pattern: // none
        case ^Ident_Pattern: // none
        case ^Typed_Pattern:
            add_single_child(list, &p.pattern, p.pattern)
            add_single_child(list, &p.type, p.type)
        case:
        }

    case ^Type:
        switch t in v.type_variant {
        case ^Bad_Type: // none
        case ^Ident_Type: // none
        case ^Constructed_Type:
            add_node_list(list, t.args[:])
        case ^Record_Type:
            add_node_list(list, t.fields[:])
        case ^Tuple_Type:
            add_node_list(list, t.components[:])
        case ^Func_Type:
            add_single_child(list, &t.domain, t.domain)
            add_single_child(list, &t.codomain, t.codomain)
        }
    
    case ^Node_List:
        //skip this
        // for &n in v.elements {
        //     add_single_child(list, &n, n)
        // }
    case ^Name: // none
    case ^Expr_Field: // none
    case ^Pattern_Field: // none
    case ^Type_Field:
        add_single_child(list, &v.type, v.type)
    case ^Match:
        add_node_list(list, v.rules[:])
    case ^Match_Rule:
        add_single_child(list, &v.pattern, v.pattern)
        add_single_child(list, &v.expr, v.expr)
    case ^Fun_Arm:
        add_node_list(list, v.args[:])
        add_single_child(list, &v.expr, v.expr)
    }
}

add_node_list :: proc(list: ^[dynamic]Node_Ref, nodes: $T/[]$E) {
    for &n in nodes {
        add_single_child(list, &n, &n.base_node)
    }
}

add_single_child :: proc(list: ^[dynamic]Node_Ref, ref: Node_Ref, node: ^Node) {
    append(list, ref)
}

add_refs_from_node_slice :: proc(children: ^[dynamic]Node_Ref, arr: []^$T) {
    loop: for node in arr {
        ref: Node_Ref

        switch &n in node.node_variant {
        case ^Decl: ref = Node_Ref(&n)
        case ^Expr: ref = Node_Ref(&n)
        case ^Pattern: ref = Node_Ref(&n)
        case ^Type: ref = Node_Ref(&n)
        case ^Node_List: continue loop
        case ^Name: continue loop
        case ^Expr_Field: ref = Node_Ref(&n)
        case ^Pattern_Field: ref = Node_Ref(&n)
        case ^Type_Field: ref = Node_Ref(&n)
        case ^Match: ref = Node_Ref(&n)
        case ^Match_Rule: ref = Node_Ref(&n)
        case ^Fun_Arm: ref = Node_Ref(&n)
        }

        append(children, ref)
    }

}

get_ref_base :: proc(ref: Node_Ref) -> Node {
    switch r in ref {
    case ^^Expr: return r^.base_node
    case ^^Pattern: return r^.base_node
    case ^^Decl: return r^.base_node
    case ^^Type: return r^.base_node
    case ^^Match: return r^.base_node
    case ^^Fun_Arm: return r^.base_node
    case ^^Expr_Field: return r^.base_node
    case ^^Pattern_Field: return r^.base_node
    case ^^Type_Field: return r^.base_node
    case ^^Match_Rule: return r^.base_node
    }
    panic("invalid Node_Ref type in get_ref_base")
}