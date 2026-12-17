# FFSM.jl — French Forest Sector Model

[![CI](https://github.com/forestmod/FFSM.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/forestmod/FFSM.jl/actions/workflows/CI.yml)
[![Documentation](https://img.shields.io/badge/docs-dev-blue.svg)](https://forestmod.github.io/FFSM.jl/dev/)

FFSM (French Forest Sector Model) is a bio-economic model of the forest sector: forest dynamics, forest
management and timber markets, on a spatially explicit (pixel) grid with regional markets.

This package is the Julia version of the model. Previous versions were written in GAMS and in C++ (FFSM++).
More information on the model: <http://ffsm-project.org>.

**[Documentation](https://forestmod.github.io/FFSM.jl/dev/)**: user guide, input data and settings, equations of the model, and
reference manual of the code.

## Installation

FFSM.jl is not registered in the Julia General registry: it is installed directly from this GitHub
repository. Julia 1.10 or newer is needed.

It is best to use a separate Julia environment for each project, so that the exact version of FFSM and of its
dependencies used in the project is recorded in the project's `Manifest.toml`. From the project folder:

```julia
julia> ]                          # enter the package manager prompt
(@v1.13) pkg> activate .          # use the environment of the current folder (Project.toml + Manifest.toml)
(myproject) pkg> add https://github.com/forestmod/FFSM.jl
```

or, equivalently, in a script:

```julia
using Pkg
Pkg.activate(".")
Pkg.add(url = "https://github.com/forestmod/FFSM.jl")
```

Notes:

- `add` installs the latest commit of the `main` branch. A given tag, branch or commit can be installed with
  `Pkg.add(url = "https://github.com/forestmod/FFSM.jl", rev = "<tag, branch or commit>")`
  (`pkg> add https://github.com/forestmod/FFSM.jl#<rev>`).
- The commit installed is recorded in the `Manifest.toml` of the environment: the same environment always
  uses the same version of the model, until `Pkg.update("FFSM")` moves it to the latest commit of the branch.
  Keep the `Project.toml` and `Manifest.toml` with the project to be able to reproduce its results (the
  random draws of the model depend also on the versions of StableRNGs.jl and Distributions.jl).
- To modify the model, use `Pkg.develop(url = "https://github.com/forestmod/FFSM.jl")` instead: the repository
  is cloned in `~/.julia/dev/FFSM` and the environment uses that folder, with your changes. Or clone the
  repository yourself and `pkg> dev /path/to/FFSM.jl`.

## Running the model

The model reads an input file (`ffsmInput.ods`, a LibreOffice spreadsheet with the settings, the scenarios
and the data) and the GIS data in its folder, and writes its outputs to the `output/` subfolder (the
`outputDirname` setting). A project folder therefore looks like:

```
myproject/
├── Project.toml, Manifest.toml    # the Julia environment, with FFSM
└── data/
    ├── ffsmInput.ods              # settings, scenarios, forest and product data
    ├── cachedInput/               # optional csv copies of the largest tables
    ├── gis/                       # GIS layers (gis_france.xml and gis/france/)
    └── output/                    # results, maps, logs (the subfolders must exist)
```

The reference data of the model for France are shipped with the package, in its `test/data` folder.
`copyExampleData` copies them to a new folder (writable), to start a project:

```julia
using FFSM
input = copyExampleData("data")      # creates ./data, returns "data/ffsmInput.ods"
m = runModel(input, "default")       # outputs in data/output/
```

`runModel(inputFile, scenarioName)` returns the whole model state, which is handy to inspect the data after
the run. Two keyword arguments have no C++ equivalent:

- `settings = Dict("simulationYears" => 5, "outputLevel" => 10)` overrides (world-level) settings after the
  scenario-specific ones have been applied;
- `ipoptOptions = Dict("tol" => 1e-9)` passes further options to Ipopt.

### From the command line

The options are those of the C++ binary: `-i` input file (relative to the current directory, default
`data/ffsmInput.ods`), `-s` scenario (default: the first one in the `scenarios` sheet), `-c` (accepted and
ignored, as the console mode is the only one) and `-h`. `--hsllib <path>` gives Ipopt the path to the HSL
library, to use the `ma27`/`ma57` linear solvers set in the `linearSolver` setting.

From a project folder whose environment has FFSM:

```bash
julia --project=. -e 'using FFSM; exit(FFSM.main(ARGS))' -- -i data/ffsmInput.ods -s default
```

From a clone of this repository, `ffsm.jl` is the same entry point and `run_single_scenario.sh` runs one
scenario with the output in `logs/<scenario>.txt`:

```bash
julia --project=/path/to/FFSM.jl -e 'using Pkg; Pkg.instantiate()'   # first time only
julia --project=/path/to/FFSM.jl /path/to/FFSM.jl/ffsm.jl -i data/ffsmInput.ods -s default
/path/to/FFSM.jl/run_single_scenario.sh data/ffsmInput.ods default
```

`run_single_scenario.sh` finds the package from its own location (also through a symlink), while the input
file, its `data` folder and `logs/` are relative to the current directory: it can be symlinked in each project
folder. Several scenarios can be run in parallel with GNU parallel, from a file with one
`./run_single_scenario.sh <input file> <scenario>` line per scenario:
`parallel --jobs <n> -a runscenarios.sh`.

Every new Julia process compiles the model first (about 30–60 s): to run many short scenarios, call
`runModel` several times from the same Julia session.

## Layout

| File | Content | C++ equivalent |
|---|---|---|
| `src/FFSM.jl` | module definition | |
| `src/utils.jl` | messages, conversions and C-compatible helpers (`cmin`/`cmax`, `%g` formatting) | `BaseClass` |
| `src/rng.jl` | random generator: a `StableRNG` seeded with the `randomSeed` setting (or random with `newRandomSeed`) | `<random>` |
| `src/odsreader.jl` | ODS (content.xml) reader | `ModelData::loadInput`, `LLData`, `InputNode` |
| `src/datamap.jl` | the forest/product data maps, including prefix queries | `std::map<string,vector<double>>` |
| `src/modeldata.jl` | settings, regions, data access and regional overriding | `ModelData`, `ModelRegion` |
| `src/gis.jl` | pixels, layers, grid loading, stochastic pixel values | `Gis`, `Layers`, `Pixel` |
| `src/carbon.jl` | carbon accounting | `Carbon` |
| `src/market.jl` | yearly market equilibrium (JuMP algebraic model, one constraint family per equation, Ipopt) | `Opt` (ADOL-C + Ipopt) |
| `src/core.jl` | init period and yearly dynamics (market, resources, management) | `ModelCoreSpatial` |
| `src/output.jl` | csv results, optimisation log, debug values, maps (ASCII grids, png) | `Output`, `Layers::print` |
| `src/run.jl` | init levels, yearly scheduler, command line, `copyExampleData` | `Init`, `Scheduler`, `ThreadManager`, `main` |
| `ffsm.jl`, `run_single_scenario.sh` | command line entry point and script to run a scenario | `ffsm` binary |
| `test/runtests.jl` | test suite entry point (see [Tests](#tests)) | |
| `test/data/` | reference data of the model for France (`ffsmInput.ods`, `gis/`, output skeleton) and the test layers (`gis/tests/`) | `data/` |
| `test/build_test_input.jl`, `test/test_layers.jl` | generators of the test input file (at each run of the tests, from `ffsmInput.ods`) and of the synthetic test layers | |
| `test/compare_outputs.jl` | compares the outputs of two runs (e.g. C++ vs Julia) | |
| `docs/` | the documentation (Documenter.jl), with the notes on the port from C++ (feasibility, status, test suite) | |

## How faithful is the port

The aim of the port was to reproduce the C++ results with the same inputs, so it follows the C++ code
closely, including several of its peculiarities:

- **Data look-ups.** Product data asked without `freeDim` are prefix queries over the sorted keys
  (`getProdData` sums all the matching entries). A year after the last one returns the last value,
  a year before the initial year the first one, with a warning (`getTimedData`; it never happens in the
  current model). Level-1 queries sum the level-2 children. Missing data
  return 0 with the same messages.
- **Randomness.** The per-pixel risk aversion, expectation types and spatial modifiers (and the optional
  initial shuffle of the layers) are drawn with Distributions.jl from a `StableRNG` (StableRNGs.jl), whose
  streams don't change between Julia versions, seeded with the `randomSeed` setting (123 when the input file
  has no such setting, as the input files written for the C++ version): two runs of the same scenario give the
  same results. With `newRandomSeed = true` the seed is random (and printed in the log). Up to v0.2 the
  model used a bit-exact replica of the C++ `std::mt19937(0)` and `normal_distribution`, to reproduce the
  C++ outputs; the results are now statistically equivalent, not identical, to the C++ ones. The
  expectation types are drawn from a normal truncated to [0, 1]: the C++ `normSample` applied only the upper
  bound, as it compared the lower bound 0 with `NULL` (no bound), and gave a few slightly negative values.
- **Arithmetic.** Floating-point expressions keep the C++ evaluation order and `std::min`/`std::max` keep
  their NaN behaviour (`cmin`/`cmax`). Up to v0.2 `pow`/`exp`/`log` were glibc's, as in the C++ binary; they
  are now Julia's `^`/`exp`/`log`, which give the same results on every platform (they can differ from glibc
  in the last bit).
- **Known C++ behaviours that are reproduced:** the `pixelIds` layer stays empty, the end-of-init
  output is an "early" print (no debug pixel values for the first optimisation-free year), the
  area of the first diameter class of the destination type in `loadExogenousForestLayers` takes
  `area_l[0][0]`, the last vHa in `getVHaByYear` uses `cumTp_exp`, and `usableDeadTimber` is
  rounded to a `float`.

The market problem is the same NLP (variables, bounds, starting point, objective and constraints,
Ipopt `tol=1e-6`, `acceptable_tol=1e-5`). Derivatives are computed by JuMP instead of ADOL-C, and
Ipopt/MUMPS are the versions shipped with Ipopt.jl. Results therefore agree within the solver
tolerance, not bit-for-bit.

Note: like the C++ code, the `detailedHV_*` file is appended whenever `outDetailedHv` is true, even
with `outputLevel` below 15 (in that case the file is not re-initialised).

## Validation against the C++ binary

This validation was done up to v0.2, with the C++-compatible random numbers. Since then the model uses
`StableRNG`: the random draws, and therefore the outputs, differ from the C++ ones as with a change of seed.

Outputs were compared with `test/compare_outputs.jl` against the C++ binary (FFSM++ commit `7884375`) on the
same inputs:

| Scenario | Years | Result |
|---|---|---|
| `debug` (2 regions, outputLevel 25) | 2013–2112 | Objective identical every year (6 digits). All discrete pixel choices (optimal dc and forest type) identical. Pre-optimisation years identical. Other values within ~1e-5 relative (the last printed digit). 40/47 ASCII maps byte-identical, the rest differ in a few cells at the last digit; png maps identical. |
| `default` (whole France) | 2013–2112 | Objective identical every year. Everything within 2.2e-5 until 2097, up to ~3e-3 in 2098 on the Corsican market (see below), within 6e-5 afterwards. Regional trade flows are degenerate (several equivalent optimal flows). Re-validated after the rewrite of the market module as an algebraic model. |
| `Windstorm_Ref` (2025 windstorm project) | 2013–2050 | Everything within 1e-5 (except some degenerate regional trade flows). |
| `Sto_M` (2025 windstorm project) | 2013–2050 | Everything within 1e-5 except in 2045 (see below). |

The larger differences come from the very small Corsican pulpwood market (~0.0025 Mm³) in
single years (2098 in `default`, 2045 in `Sto_M`); the two versions re-converge the following year.
In these flat directions of the objective, `tol = 1e-6` gives only about 1e-4–5e-3 relative accuracy,
in **both** versions. Re-solving with `tol = 1e-11` shows that neither default-tolerance solution
is exact there, so these are not porting errors.

| Run time (single run) | C++ | Julia |
|---|---|---|
| `debug` (100 years, heavy pixel-level debug output) | 6m56s | 2m47s |
| `default` (100 years) | 32m40s | 4m28s |
| `Windstorm_Ref` / `Sto_M` (38 years, 3121 additional mortality maps) | 18m40s, 8.1 GB RAM | 2m56s–3m17s, 3.0 GB RAM |

The first run in a fresh Julia session also includes about 30–60 s of compilation.

## Tests

```julia
using Pkg
Pkg.test("FFSM")                     # in an environment with FFSM (~6 min; ~35 min on Julia 1.10)
```

or, from a clone of the repository:

```bash
julia --project=. -e 'using Pkg; Pkg.test()'                       # all (~6 min)
FFSM_SKIP_SCENARIOS=1 julia --project=. -e 'using Pkg; Pkg.test()' # only the unit tests and the short runs
FFSM_TESTS=t_base,t_pathogen julia --project=. test/behaviour_tests.jl
```

- `runtests.jl`: unit tests of the helpers, short runs of the `debug` scenario of `test/data/ffsmInput.ods`,
  random seeding (`randomSeed`, `newRandomSeed`) and `initialRandomShuffle`;
- `behaviour_tests.jl`: the 48 `t_*` scenarios of `test/build_test_input.jl` (2 regions, 2013–2020, one
  change each: settings, forData/prodData/forToProd/pathRules overrides, GIS layers, output options). It
  checks the accounting identities and that each change moves the model in the expected direction with a
  reasonable magnitude.

The tests run on copies of the data in temporary folders, never in `test/data`. They run on GitHub Actions
(Linux, Julia 1.10 and the latest release) at every push and pull request.

The tests that compared the outputs with the C++ binary (`exact_tests.jl` and the reference outputs) were
removed after v0.2, when the model stopped using the C++-compatible random numbers.

The input file of the scenarios is built at each run of the tests from `test/data/ffsmInput.ods`, so a change of
the reference data is used by the tests without other steps. To look at it:

```bash
julia --project=. test/build_test_input.jl myfolder   # writes myfolder/ffsm_tests.ods
```

See [docs/src/development/tests.md](docs/src/development/tests.md) for the scenarios, what is checked and the
issues of the model found while writing the tests.

## License and authors

FFSM is free software, released under the GNU General Public License version 3 with the exceptions stated at
the top of [COPYING](COPYING) (in short: results published from a modified version of the model require the
publication of the modified source code). Authors: see [AUTHORS](AUTHORS) and <http://ffsm-project.org>.
