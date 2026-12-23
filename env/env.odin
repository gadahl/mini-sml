package env;

import "core:fmt"


Env :: struct {
    type_name_env: map[string]int,
    var_name_env: map[string]int,
    fixity_env: map[string]int,
    parent: ^Env
}

lookup_value :: proc(env: ^Env, name: string) -> Maybe(int) {
    if name in env.var_name_env {
        return env.var_name_env[name]
    }
    else if env.parent != nil {
        return lookup_value(env.parent, name)
    }
    else {
        return nil
    }
}

put_value :: proc(env: ^Env, name: string, value: int) {
    map_insert(&env.var_name_env, name, value)
}


main :: proc() {
    env := Env { 
        var_name_env=make(map[string]int) 
    }

    put_value(&env, "i", 19)
    put_value(&env, "sum", 4)
    
    fmt.printfln("%#v", env)
}