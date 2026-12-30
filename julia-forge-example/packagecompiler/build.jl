using Libdl
using PackageCompiler

length(ARGS) == 1 || error("usage: build.jl PREFIX")
prefix = abspath(only(ARGS))
here = @__DIR__
source_root = dirname(here)  # the shared app/ lives next to this directory
app_source = joinpath(source_root, "app")
app_dest = joinpath(prefix, "share", "julia-forge-example-packagecompiler", "app")
libexec = joinpath(prefix, "libexec", "julia-forge-example-packagecompiler")
sysimage = joinpath(libexec, "julia-forge-example-packagecompiler." * Libdl.dlext)

mkpath(dirname(app_dest))
mkpath(libexec)
cp(app_source, app_dest; force=true)
cp(joinpath(here, "launch.jl"), joinpath(libexec, "launch.jl"); force=true)

if Sys.iswindows()
    # CI runners ship other MinGW/MSYS toolchains (C:\mingw64, Strawberry Perl, ...).
    # PackageCompiler appends its own mingw artifact to PATH, so a stray ld.exe found
    # earlier gets mixed with the artifact's gcc and fails at link time
    # (crtbegin.o: lseek: Bad file descriptor). Drop every PATH entry with an ld.exe.
    entries = split(ENV["PATH"], ';'; keepempty=false)
    ENV["PATH"] = join(filter(d -> !isfile(joinpath(d, "ld.exe")), entries), ';')
end

create_sysimage(
    [:JuliaForgeExample];
    project=app_source,
    sysimage_path=sysimage,
    precompile_execution_file=joinpath(here, "precompile.jl"),
    incremental=true,
    cpu_target="generic",
)

if Sys.iswindows()
    scripts = joinpath(prefix, "Scripts")
    mkpath(scripts)
    wrapper = """@echo off
set "JFE_PREFIX=%~dp0.."
"%JFE_PREFIX%\\Library\\bin\\julia.exe" --startup-file=no --history-file=no -J "%JFE_PREFIX%\\libexec\\julia-forge-example-packagecompiler\\julia-forge-example-packagecompiler.dll" --project="%JFE_PREFIX%\\share\\julia-forge-example-packagecompiler\\app" "%JFE_PREFIX%\\libexec\\julia-forge-example-packagecompiler\\launch.jl" %*
exit /b %ERRORLEVEL%
"""
    write(joinpath(scripts, "julia-forge-example-packagecompiler.bat"), wrapper)
else
    bindir = joinpath(prefix, "bin")
    mkpath(bindir)
    wrapper = """#!/bin/sh
set -eu
JFE_PREFIX=\$(CDPATH= cd -- "\$(dirname -- "\$0")/.." && pwd)
exec "\$JFE_PREFIX/bin/julia" --startup-file=no --history-file=no -J "\$JFE_PREFIX/libexec/julia-forge-example-packagecompiler/julia-forge-example-packagecompiler.$(Libdl.dlext)" --project="\$JFE_PREFIX/share/julia-forge-example-packagecompiler/app" "\$JFE_PREFIX/libexec/julia-forge-example-packagecompiler/launch.jl" "\$@"
"""
    path = joinpath(bindir, "julia-forge-example-packagecompiler")
    write(path, wrapper)
    chmod(path, 0o755)
end
