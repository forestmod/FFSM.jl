# From the C++ version

This page is for those who know the C++ version (FFSM++) or its [reference manual](https://ffsm.beta-lorraine.fr/referenceManual/html/): where the code of each class is now.
Functions generally keep the name of the C++ methods.

## Classes

| C++ class | Julia | Page |
|:---|:---|:---|
| `ModelCoreSpatial` | functions on the model, cached settings in [`FFSM.CoreState`](@ref) | [Core](@ref) |
| `Opt` | [`FFSM.buildMarketModel`](@ref), [`FFSM.solveMarket!`](@ref) (rewritten with JuMP) | [Market](@ref) |
| `ModelData` | [`FFSM.ModelData`](@ref), [`FFSM.DataMap`](@ref) | [Settings and data](@ref) |
| `ModelRegion` | [`FFSM.ModelRegion`](@ref) | [Settings and data](@ref) |
| `BasicData`, `forType`, `forToProd`, `reclRule`, `pathRule`, `scenarioData` | [`FFSM.BasicData`](@ref), [`FFSM.ForType`](@ref), [`FFSM.ForToProd`](@ref), [`FFSM.ReclRule`](@ref), [`FFSM.PathRule`](@ref), [`FFSM.ScenarioData`](@ref) | [Settings and data](@ref) |
| `LLData`, `InputNode`, `UnZip`, `Zip` | [`FFSM.LLData`](@ref), [`FFSM.loadInput`](@ref) (with EzXML and ZipArchives) | [Settings and data](@ref) |
| `Gis`, `Layers`, `LegendItems`, `Pixel` | [`FFSM.Gis`](@ref), [`FFSM.Layer`](@ref), [`FFSM.LegendItem`](@ref), [`FFSM.Pixel`](@ref) | [Space](@ref) |
| `Carbon` | [`FFSM.Carbon`](@ref) | [Carbon](@ref) |
| `Output` | [`FFSM.OutputState`](@ref), [`FFSM.printOutput!`](@ref) | [Output](@ref) |
| `Init`, `Scheduler`, `MainProgram`, `ThreadManager` | [`FFSM.FFSMModel`](@ref), [`runModel`](@ref), [`FFSM.runScheduler!`](@ref) | [Run and random numbers](@ref) |
| `BaseClass` | [`FFSM.msgOut`](@ref) and other helpers | [Utilities](@ref) |
| `iskey`, `iiskey`, `iisskey` | tuples, as keys of dictionaries | |
| `AnyOption` | [`FFSM.main`](@ref) | [Run and random numbers](@ref) |
| `ModelCore` | not ported: the non-spatial model | |
| `MainWindow`, `MapBox`, `ScenarioSelectionWidget` | not ported: the graphical interface | |
| `ReclassRules`, `Sandbox`, `MyADOLC_NLP`, `Ipopt_nlp_problem_debugtest` and the other test classes | not ported: not used, or for tests | |

## Main differences in the code

- **State.** The C++ objects reach each other through the pointers of `ThreadManager` (`MTHREAD->MD`). Here there is a single object, [`FFSM.FFSMModel`](@ref), given as first argument (`m.MD`, `m.GIS`, ...).
- **Functions that change their arguments** end with `!`, as usual in Julia: `runMarketModule` is now `runMarketModule!`.
- **Indices** start from 1. The optimal diameter classes and forest types stored in the pixels (`optDc`, `optFtChosen`, `optDcChosen`) are still 0-based, as in the output.
- **Layer values** are stored by layer, not by pixel.
- **Market problem.** The derivatives are computed by JuMP instead of ADOL-C, so there is no index to keep when adding a variable or an equation.

## Differences in the results

With the same inputs the two versions gave the same results within the tolerance of the solver, until version 0.2. Since then the random draws are different, and the following have been added:

- `share` in the `forToProd` sheet: volume of a forest type usable for each product;
- `expcost`: [exploitation costs](@ref "Exploitation costs");
- new attempts of the solver when the market of a year isn't solved.

The details are in [FFSM++ → Julia port: status](@ref).
