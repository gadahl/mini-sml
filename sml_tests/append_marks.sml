infix @;
fun append_marks str = let
    val cs = explode str;
    val cs' = cs @ "...?!";
    in implode cs
end