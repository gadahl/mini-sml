infix 5 + -;
infix 6 *;
val [a1, a2] = a;
val (num, str) = (3, "hi");
val {x=x0, y=y0, w=w0, h=h0} = rect;
val area = case rect of {w=w, h=h, ...} => w*h;
val area2 = case rect of {w, h, ...} => w*h;
val area3 = #w rect * #h rect