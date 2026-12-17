# Main functions

These are the functions needed to run the model and to read its results. Only `runModel` and `copyExampleData` are exported: for the others write `using FFSM: getForData, getProdData`,
or `FFSM.getForData(...)`.

The other pages of the reference manual have all the functions and types of the model, by source file, with a link to their code: they are for those who want to understand or modify it.

```@docs
FFSM
runModel
copyExampleData
```

## Reading the results

```@docs; canonical=false
FFSM.getForData
FFSM.getProdData
FFSM.getRegionIds
FFSM.getForTypeIds
FFSM.getStock
FFSM.getCumSavedEmissions
FFSM.regionPixels
```

Most of the functions have the model `m` returned by `runModel` as first argument; `getRegionIds` and `getForTypeIds` have its part `m.MD`. For example, the volumes by forest type in each region:

```julia
using FFSM: getForData, getRegionIds, getForTypeIds
[(region, ft, getForData(m, "vol", region, ft, "DIAM_ALL", 2020)) for region in getRegionIds(m.MD, 2), ft in getForTypeIds(m.MD)]
```

## Names used in the data requests

| Name | Text | Meaning |
|:---|:---|:---|
| `FFSM.FT_ALL` | `"FT_ALL"` | sum of all the forest types |
| `FFSM.DIAM_ALL` | `"DIAM_ALL"` | sum of all the diameter classes |
| `FFSM.DIAM_PROD` | `"DIAM_PROD"` | all the diameter classes except the first |
| `FFSM.DIAM_FIRST` | `"DIAM_FIRST_CLASS"` | first diameter class |
| `FFSM.PROD_ALL`, `FFSM.PROD_PRI`, `FFSM.PROD_SEC` | the same | all, primary or transformed products |
| `FFSM.DATA_NOW` | -1 | current year (after a run, the last one) |
