```@meta
CurrentModule = FFSM
```

# Run and random numbers

State of the model, initialisation, yearly loop and command line (`src/run.jl`), and random number generator (`src/rng.jl`).

```@autodocs
Modules = [FFSM]
Pages = ["run.jl", "rng.jl"]
Filter = t -> t !== runModel && t !== copyExampleData
```
