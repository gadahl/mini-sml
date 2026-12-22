infix 5 + -;
infix 6 * /;
fun f a b = a + b + a*b;
fun g x = f x 2;
fun h 0 = 1
    | h n = h (n-1) + 1;
fun h' 0 = 1
    | h' 1 = 3
    | h' 2 = 5
    | h' n = h (n-1) + 1;
val k = g 3 + f 4 3;