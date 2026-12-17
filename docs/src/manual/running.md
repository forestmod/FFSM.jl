# Running the model

## Folder of a project

The model reads an input file and the spatial data in its folder, and writes its results in the `output` subfolder:

```
myproject/
├── Project.toml, Manifest.toml    # Julia environment, with FFSM
└── data/
    ├── ffsmInput.ods              # settings, scenarios, forest and product data
    ├── cachedInput/               # optional: csv copies of the largest tables
    ├── gis/                       # spatial data (gis_france.xml and gis/france/)
    └── output/                    # results, maps, logs (the subfolders must exist)
```

[`copyExampleData`](@ref) creates the `data` folder with the reference data for France.

## From Julia

The examples of this page are run when the documentation is built, with the `debug` scenario (two regions) for three years:

```@example run
using FFSM
folder = joinpath(mktempdir(), "data")        # any new folder
input = copyExampleData(folder)
m = redirect_stdout(devnull) do               # without the long log of the simulation
    runModel(input, "debug"; settings = Dict("simulationYears" => 3, "outputLevel" => 15))
end
nothing # hide
```

[`runModel`](@ref) takes the input file and the name of the scenario (by default the first one of the file). Its keyword arguments
are optional:

- `settings` changes some settings, after those of the scenario: handy for a quick test or a sensitivity analysis;
- `ipoptOptions` gives other options to the solver, e.g. `Dict("tol" => 1e-9)`;
- `hsllib`: see [HSL linear solvers](@ref).

### Reading the results

`runModel` returns the whole state of the model ([`FFSM.FFSMModel`](@ref)). All the data, given or computed, can be read by region and year with
[`getForData`](@ref FFSM.getForData) and [`getProdData`](@ref FFSM.getProdData). For France (11000) they return the sum of the modelled regions (here only the two of `debug`):

```@example run
using FFSM: getForData, getProdData
for y in 2012:2015
    volume = getForData(m, "vol", 11000, "FT_ALL", "DIAM_ALL", y)     # Mm³
    harvest = getForData(m, "hV", 11000, "FT_ALL", "DIAM_ALL", y)     # Mm³
    price = getProdData(m, "pl", 11001, "softWRoundW", y)             # €/m³, one region
    println(y, ": ", join(round.((volume, harvest, price); digits = 1), ", "))
end
```

The sum makes no sense for prices: ask them by region. The available names are in [Forest and product data](@ref).

The same results are in csv files (see [Output data](@ref)), readable with any software:

```@example run
file = joinpath(folder, "output", "results", "productData_debug.csv")
foreach(println, first(eachline(file), 4))
```

## From the command line

From the folder of a project whose environment has FFSM:

```bash
julia --project=. -e 'using FFSM; exit(FFSM.main(ARGS))' -- -i data/ffsmInput.ods -s default
```

| Option | Meaning |
|:---|:---|
| `-i`, `--input_file` | input file, relative to the current folder (default: `data/ffsmInput.ods`) |
| `-s`, `--scenario` | scenario (default: the first one of the input file) |
| `--hsllib` | path of the HSL library |
| `-c`, `--console` | accepted and ignored, for compatibility with the C++ version |
| `-h`, `--help` | help |

A clone of the repository also has `ffsm.jl`, with the same options, and the script `run_single_scenario.sh`, which writes the log in `logs/<scenario>.txt`:

```bash
julia --project=/path/to/FFSM.jl /path/to/FFSM.jl/ffsm.jl -i data/ffsmInput.ods -s default
/path/to/FFSM.jl/run_single_scenario.sh data/ffsmInput.ods default
```

## Several scenarios

Scenarios are independent, and write different files unless `outputSingleFile` is true: they can run at the same time, each in
its own process. With [GNU parallel](https://www.gnu.org/software/parallel/), write one line by scenario in a file:

```bash
./run_single_scenario.sh data/ffsmInput.ods scenario1
./run_single_scenario.sh data/ffsmInput.ods scenario2
```

and run it with `parallel --jobs 4 -a runscenarios.sh`.

Each new process first compiles the model (30–60 s). To run many short scenarios it is better to call `runModel` several times in the same Julia session.

## Random numbers

The multipliers of the growth, the expectations and the risk aversion of each pixel are drawn at the start of the simulation, with the
`randomSeed` setting: two runs of the same scenario give the same results. With `newRandomSeed` every run is different: the
seed is printed in the log, and a random number is added to the name of the scenario, so that the repetitions don't overwrite each other.

## If the market is not solved

After a large change from one year to the next (e.g. when the timber of a windstorm ends) the solver may not find the equilibrium at the first attempt. The model
then prints a warning and tries again with other options of the solver. If this is not enough, the simulation stops with a critical error. Things to
check:

- the last year in `output/optimisationLogs/`, and the last lines of the log;
- a resource that goes to zero: set a small `overharvestingAllowance`;
- a sudden change in the data of that year: spread it over more years.
