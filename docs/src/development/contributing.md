# Contributing

## Source code

```bash
git clone https://github.com/forestmod/FFSM.jl
```

or, from Julia, `Pkg.develop(url = "https://github.com/forestmod/FFSM.jl")`, which clones it in `~/.julia/dev/FFSM`. Bugs and questions can be reported in the
[issues](https://github.com/forestmod/FFSM.jl/issues).

| Folder | Content |
|:---|:---|
| `src/` | the model: see the [reference manual](@ref "Main functions") |
| `test/` | tests; `test/data/` has the reference data |
| `docs/` | this documentation |

If you use [Revise.jl](https://timholy.github.io/Revise.jl), load it before FFSM to apply the changes of the code without starting Julia again.

## Adding a parameter

1. Use it in the code: `getProdData(m, "myParam", region, product)` or `getForData`. If it is optional, [`FFSM.getOptionalProdData`](@ref) gives a default value for the input files that don't have it.
2. Add it to the `forData` or `prodData` sheet of `test/data/ffsmInput.ods`, with a value that doesn't change the results of the `default` scenario, and describe it in the `meta` sheet.
3. Add a test scenario to `test/build_test_input.jl`, and what is expected from it to `test/behaviour_tests.jl`.
4. Describe it in the page of its module.

The reference input file has only the `debug` and `default` scenarios: the scenarios of the tests are added to a temporary copy.

## Adding an equation to the market

The variables, the objective function and the constraints are in [`FFSM.buildMarketModel`](@ref), written as in the [JuMP documentation](https://jump.dev/JuMP.jl/stable/), and their data in [`FFSM.marketData`](@ref).
JuMP computes the derivatives. Check that the functions are defined and smooth for all the values the solver can try (e.g. no negative base in a power).

## Tests

```julia
using Pkg
Pkg.test("FFSM")
```

The complete tests take about 10 minutes (more than 30 on Julia 1.10). To run only a part of them, from the folder of the repository:

```bash
FFSM_SKIP_SCENARIOS=1 julia --project=. -e 'using Pkg; Pkg.test()'      # without the scenarios
FFSM_TESTS=t_base,t_expCost julia --project=. -e 'using Pkg; Pkg.test()' # only these scenarios
```

They are run by GitHub at every push, on Julia 1.10 and on the latest version. The scenarios are described in [FFSMj test suite](@ref).

## Documentation

The documentation is made with [Documenter.jl](https://documenter.juliadocs.org). To build it on your computer, from the folder of the repository:

```bash
julia --project=docs -e 'using Pkg; Pkg.instantiate()'     # first time only
julia --project=docs docs/make.jl
```

and open `docs/build/index.html`. It takes about two minutes, as it also runs the examples.

- The pages are in `docs/src`, in Markdown.
- The reference manual comes from the docstrings in the code: every new function should have one. The build fails if a link is wrong or a docstring is not in the manual.
- [Settings](@ref) and [Forest and product data](@ref) come from the sheets `settings` and `meta` of the reference input file: change the descriptions there.

GitHub builds and publishes the documentation at every push to `main`.
