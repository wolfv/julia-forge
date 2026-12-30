# Precompiled Julia application examples

Two ways to ship the same small Julia command-line application (`app/`) as a
conda package that reuses the `julia` package from julia-forge instead of
bundling its own Julia runtime. The application is the same `@main` function in
both; only the way it is compiled and launched differs.

| | [`packagecompiler/`](packagecompiler) | [`juliac/`](juliac) |
|---|---|---|
| Package | `julia-forge-example-packagecompiler` | `julia-forge-example-juliac` |
| Tool | [PackageCompiler.jl](https://github.com/JuliaLang/PackageCompiler.jl) sysimage | [JuliaC.jl](https://github.com/JuliaLang/JuliaC.jl) `--trim=safe` executable |
| What is installed | custom sysimage (`libexec/…/*.so`) loaded by `julia -J`, plus a launcher script | one native executable (`bin/…`) linked against `libjulia` |
| Executable / sysimage size | **194,034,472 bytes (185 MiB)** | **3,055,072 bytes (2.9 MiB)** |
| Package (`.conda`) size | **37,053,044 bytes (35.3 MiB)** | **655,334 bytes (640 KiB)** |
| Needs trim-safe code | no, any Julia code works | yes, dynamic dispatch that cannot be resolved fails the build |
| Startup | starts a full Julia runtime with the sysimage | starts the compiled executable directly |
| Julia at run time | `julia ==<version>` (runs the sysimage) | `julia ==<version>` (provides `libjulia`) |

Sizes are for linux-64 with Julia 1.13.6 and were measured from the packages
built by the recipes here. The JuliaC executable is about 64 times smaller
unpacked (57 times as a `.conda`) because `--trim` removes everything the
program cannot reach, while the sysimage contains the whole Julia base system
plus the application. Other platforms differ in absolute size.

Both packages depend on the exact `julia` version they were built with.

## Choosing

- Use the **PackageCompiler** example when the application uses dynamic Julia
  features, packages that are not trim-safe, or needs the full Julia runtime
  (for example `Pkg`, `eval`, or the REPL stdlibs).
- Use the **JuliaC** example for small, self-contained command-line tools where
  size and a plain native executable matter and the code can be trimmed.

## Notes on the JuliaC example

- `juliac/entry.jl` is just `import JuliaForgeExample: main`. JuliaC compiles
  `Main.main`, which `Base.should_use_main_entrypoint()` accepts because the
  imported `main` was declared with `@main`.
- Trimmed code needs `Core.stdout` instead of the `stdout` global. The app picks
  it with a `@generated` function that runs inside the trimming compiler, because
  JuliaC precompiles the package in a separate process without `--trim` and a
  `const` or `@static` check cannot see it. See
  [JuliaC.jl#238](https://github.com/JuliaLang/JuliaC.jl/issues/238).
- The recipe builds against conda-forge's glibc 2.17 sysroot (`variants.yaml`).
  With the newest sysroot, every executable linked by the conda toolchain is
  marked as needing x86-64-v3 and fails to start on CPUs without AVX2.
- It also sets `JULIA_CPU_TARGET` to the values used by the conda-forge `julia`
  feedstock, so JuliaC does not compile for the build machine's CPU.
- JuliaC records a `RUNPATH` to the Julia prefix; conda relinking rewrites it to
  `$ORIGIN/../lib:$ORIGIN/../lib/julia`, so the package relocates normally.
