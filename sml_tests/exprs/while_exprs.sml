infix < ;
val x' = while x < limit
do increase x;

val y' = case y of 
    nothing => ""
    | some_n => tostring n;