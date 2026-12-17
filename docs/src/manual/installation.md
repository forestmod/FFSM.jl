# Installation

FFSM.jl needs Julia 1.10 or newer ([download](https://julialang.org/downloads/)), on Linux, Windows or macOS. Everything
else (the Ipopt solver included) is installed with the package: nothing has to be compiled.

The package is not in the General registry of Julia: it is installed from its GitHub repository.

## In the environment of a project

Use a separate Julia environment for each project. From the folder of the project:

```julia
using Pkg
Pkg.activate(".")
Pkg.add(url = "https://github.com/forestmod/FFSM.jl")
```

- This installs the last commit of the `main` branch. For a given tag, branch or commit, add `rev = "..."`.
- The commit is recorded in the `Manifest.toml` of the project, which always uses the same version of the model until
  `Pkg.update("FFSM")`.
- Keep `Project.toml` and `Manifest.toml` with the project, to be able to reproduce its results: the random draws of the model
  also depend on the versions of StableRNGs.jl and Distributions.jl.

## To modify the model

```julia
Pkg.develop(url = "https://github.com/forestmod/FFSM.jl")
```

The repository is cloned in `~/.julia/dev/FFSM`, and the project uses that folder, with your changes. See
[Contributing](@ref).

## HSL linear solvers

Ipopt uses the MUMPS linear solver by default. The HSL solvers `ma27` and `ma57` can be faster, but need a
licence (free for academic use): get the library from [licences.stfc.ac.uk](https://licences.stfc.ac.uk/product/julia-hsl), set the
`linearSolver` setting, and give the path of the library to the model:

```julia
runModel(input, "default"; hsllib = "/path/to/libhsl.so")
```

!!! warning
    This option has never been tested with the Julia version.
