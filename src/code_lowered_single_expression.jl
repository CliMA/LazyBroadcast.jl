# General case: do nothing (identity)
substitute(x, code) = x
substitute(x::Core.SSAValue, code) = substitute(code[x.id], code)
substitute(s::Symbol, code) = s
# code_info lowers in Main, whose globals are the names in the expression
substitute(x::GlobalRef, code) = x.mod === Main ? x.name : x
# Expression: recursively substitute for Expr
substitute(e::Expr, code) =
    Expr(substitute(e.head, code), substitute.(e.args, Ref(code))...)

function code_info(expr::Expr)
    lc = Base.Meta.lower(Main, expr)
    if lc isa Symbol
        return code_info(lc)
    else
        return code_info(lc.args[1])
    end
end
code_info(s::Symbol) = s
code_info(ci::Core.CodeInfo) = ci.code
function code_lowered_single_expression(expr)
    code = code_info(expr) # vector
    if code isa Symbol
        return code
    else
        # Lowering can end by returning the assigned variable instead of the
        # value of the last call, so the last call is the expression.
        last_call = findlast(st -> Base.Meta.isexpr(st, :call), code)
        s = string(substitute(code[last_call], code))
        return Base.Meta.parse(s)
    end
end
