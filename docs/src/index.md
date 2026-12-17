# FFSM.jl

**FFSM** (French Forest Sector Model) is a bio-economic model of the forest sector. It couples:

- a **forest dynamics** module, based on the national forest inventory: volumes and areas by forest type and diameter
  class, in each pixel of a grid (8 km for France);
- a **market** module: yearly partial equilibrium of the markets of primary and transformed wood products, with regional
  and international trade;
- a **management** module: what the forest owners plant after the harvest, according to the returns they expect;
- the **carbon balance** of the sector: forest biomass, wood products, substitution and emissions.

![Flow of information between the modules of the model](assets/ffsmflowchart.png)

It is used to study the effects of climate change, disturbances (windstorms, fires, pathogens) and policies (carbon price,
subsidies, taxes) on the forest sector: see the [Publications](@ref).

FFSM.jl is the Julia version of the model. It replaces the C++ version (FFSM++), which in turn replaced the one in GAMS.

## Quick start

```julia
using Pkg
Pkg.add(url = "https://github.com/forestmod/FFSM.jl")

using FFSM
input = copyExampleData("data")       # reference data for France, in ./data
m = runModel(input, "default")        # results in ./data/output/
```

## Where to find what

| I want to... | Go to |
|:---|:---|
| install the model | [Installation](@ref) |
| run a scenario and read its results | [Running the model](@ref) |
| prepare a scenario, or change the data | [Input data](@ref), [Settings](@ref), [Forest and product data](@ref), [Spatial data](@ref) |
| understand the output files and the units | [Output data](@ref) |
| know the equations of the model | [Structure of the model](@ref), and the pages of each module |
| know what a function does, or find it in the source code | [Main functions](@ref), [Index of the functions](@ref) |
| find the equivalent of a C++ class | [From the C++ version](@ref) |
| modify the model | [Contributing](@ref) |

## License and authors

FFSM is free software, released under the GNU General Public License version 3, with the exceptions stated at the top of
[COPYING](https://github.com/forestmod/FFSM.jl/blob/main/COPYING): in short, if you publish results obtained with a modified
version of the model, you must also publish your modifications.

The model is developed at the *Bureau d'Économie Théorique et Appliquée* (BETA) and, before, at the *Laboratoire d'Économie
Forestière* (LEF), in Nancy, France. The team and the history of the model are on the
[website of the project](https://ffsm.beta-lorraine.fr/wiki/en/team/home).
