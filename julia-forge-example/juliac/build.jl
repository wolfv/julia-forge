using JuliaC

length(ARGS) == 1 || error("usage: build.jl PREFIX")
prefix = abspath(only(ARGS))
here = @__DIR__
source_root = dirname(here)  # the shared app/ lives next to this directory

# Executables go next to libjulia on Windows (DLLs are found via the exe's directory);
# on Unix JuliaC records a RUNPATH to the Julia prefix, which conda relinking rewrites
# to a relocatable $ORIGIN/@loader_path path.
bindir = Sys.iswindows() ? joinpath(prefix, "Library", "bin") : joinpath(prefix, "bin")
mkpath(bindir)

if Sys.iswindows()
    # CI runners ship other MinGW/MSYS toolchains (C:\mingw64, Strawberry Perl, ...).
    # JuliaC links with the MinGW artifact appended to PATH, so a stray ld.exe found
    # earlier gets mixed with the artifact's gcc and fails at link time
    # (crtbegin.o: lseek: Bad file descriptor). Drop every PATH entry with an ld.exe.
    entries = split(ENV["PATH"], ';'; keepempty=false)
    ENV["PATH"] = join(filter(d -> !isfile(joinpath(d, "ld.exe")), entries), ';')
end

builddir = mktempdir()
cd(builddir) do
    JuliaC._main_cli([
        "--output-exe", "julia-forge-example-juliac",
        "--project", joinpath(source_root, "app"),
        "--trim=safe", "--experimental",
        joinpath(here, "entry.jl"),
    ])
end
exe = "julia-forge-example-juliac" * (Sys.iswindows() ? ".exe" : "")
cp(joinpath(builddir, exe), joinpath(bindir, exe); force=true)
