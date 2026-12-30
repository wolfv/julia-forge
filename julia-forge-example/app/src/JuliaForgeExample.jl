module JuliaForgeExample

# `main` is the application entry point (see `@main` in the Julia manual).
# `julia -m JuliaForgeExample` and `juliac/entry.jl` and `packagecompiler/launch.jl` both end up here.
public main

function print_help(io::IO)
    println(io, "Usage: julia-forge-example [NAME ...]")
    println(io, "Print a greeting from a precompiled Julia application.")
end

"""
    run(args, io=stdout)::Cint

Application logic. `io` is a parameter so that a JuliaC (`--trim`) entry point can
pass `Core.stdout`, a concretely typed handle that trimming can analyze, while
regular (non-JuliaC) runs keep using `stdout`.
"""
function run(args, io::IO=stdout)::Cint
    if any(arg -> arg in ("-h", "--help"), args)
        print_help(io)
        return 0
    end

    names = isempty(args) ? ["world"] : args
    println(io, "Hello, ", join(names, ", "), "!")
    println(io, "Running precompiled Julia ", VERSION, " on ", Sys.MACHINE)
    return 0
end

# JuliaC compiles `Main.main` with `--trim`, where the `stdout` global is not
# statically resolvable, so `Core.stdout` must be used there. JuliaC precompiles the
# package in a separate process without `--trim`, so a plain `@static`/`const` check
# cannot see it. A generated function is instead evaluated when the method is
# inferred, i.e. inside the trimming compiler process, where JLOptions().trim is set.
@generated function app_stdout()
    Base.JLOptions().trim != 0 ? :(Core.stdout) : :(stdout)
end

(@main)(args)::Cint = run(args, app_stdout())

end
