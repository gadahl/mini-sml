package env

Ctx :: struct {
    type_name_set: map[string]struct{}, // the set of names for type constructors, e.g. `list` or `int`
    env: ^Env
}