# Output data

The results are in the `output` folder next to the input file (setting `outputDirname`), in these subfolders. `outputLevel` sets what is printed:

| From level | Files |
|:---|:---|
| 10 | `optimisationLogs/<scenario>.txt`: for each year, whether the market was solved, iterations and value of the objective |
| 15 | `results/forestData_<scenario>.csv`, `results/productData_<scenario>.csv`, `results/carbonBalance_<scenario>.csv` |
| 18 | `maps/`: layers as ASCII grids (`asciiGrids`), with their categories (`cats`) and colours (`colr`), in the years of `mapsOutYears` |
| 20 | `maps/bitmaps/`: layers as png images |
| 25 | `debugs/debugPxValues_<scenario>.csv`: values of each pixel (very large) |

With `outDetailedHv` there is also `results/detailedHV_<scenario>.csv`, with the harvest by forest type, diameter class and product.

The subfolders must exist: [`copyExampleData`](@ref) creates them.

## Format of the results

The result files have one value by row, with fields separated by `;` (setting `outputFieldDelimiter`), also at the end of the row:

| File | Columns |
|:---|:---|
| `forestData` | `scen`, `parName`, `country`, `region`, `forType`, `freeDim`, `year`, `value` |
| `productData` | `scen`, `parName`, `country`, `region`, `prod`, `freeDim`, `year`, `value` |
| `carbonBalance` | `scen`, `country`, `region`, `balItem`, `year`, `value` |

- `freeDim` is the diameter class in the forest data (only with `forestDiamDetailedOutput`), and the region of destination in the regional trade (`rt`).
- With `outputHumanReadable` the years are in columns, and the files are written only at the end of the simulation.
- With `outputSingleFile` all the scenarios are in the same files. Running a scenario again replaces its rows.

The variables are those of the settings `outForVariables` and `outProdVariables`. The frequency is set by `outStepRange` and `outYears`.

## Units and timing

| Variable | Unit | When |
|:---|:---|:---|
| Volumes (`vol`) | Mm³ | end of the year |
| Harvest (`hV`), mortality (`vMort`) | Mm³ | during the year; the harvest is the first event of the year |
| Available timber (`in`) | Mm³ | start of the year |
| Forest area (`forArea`), harvested and regeneration area | ha | end of the year |
| Volume by hectare (inside the model) | m³/ha | |
| Prices (`pl`, `pw`) | €/m³ | |
| Expected returns (`expReturns`) | €/ha/year | |
| Policy balances (`polBal_*`) and surpluses | M€ | |
| Forest layers (`forArea_*` maps) | m² | end of the year |

In the policy balances a negative value is a cost for the public budget (subsidy), a positive one a revenue (tax).

The other variables are in [Forest and product data](@ref).

## Balance of the products

For the transformed products, in each region:

```math
dl = sl + \text{imports from the other regions} - \text{exports to the other regions}
```

so that `sl`, the supply for the national market, includes what is sent to other regions, and `dl` includes what comes from them. For the primary products the
residuals of the other products (`a_pr`) are added to the supply.

Trade with the rest of the world is apart: `sa` are the exports of primary products and `da` the imports of transformed products. Total supply and demand are
`st = sl + sa` and `dt = dl + da`.

## Carbon balance

| `balItem` | Content (Mt CO₂) |
|:---|:---|
| `STOCK_INV` | inventoried biomass, alive and dead |
| `STOCK_EXTRA` | non-inventoried biomass: branches, roots... |
| `STOCK_PRODUCTS` | wood products in use |
| `EM_ENSUB` | emissions avoided by energy substitution, cumulated |
| `EM_MATSUB` | emissions avoided by material substitution, cumulated |
| `EM_FOROP` | emissions of forest operations and transport, cumulated (negative) |

See [Carbon balance of the sector](@ref).
