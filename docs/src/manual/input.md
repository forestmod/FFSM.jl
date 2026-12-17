# Input data

The non-spatial data are in a spreadsheet in OpenDocument format (`.ods`), which the model reads directly: no spreadsheet software
is needed to run it. The spatial data are in separate files (see [Spatial data](@ref)).

In each sheet the first row has the names of the columns. The rows whose first cell is empty or starts with `#` are comments.

| Sheet | Content | Columns |
|:---|:---|:---|
| `scenarios` | available scenarios and their override sheets | `id`, `shortDesc`, `longDesc`, `settingTable`, `forDataTable`, `prodDataTable`, `forToProdTable`, `pathTable`, `settingFile` |
| `settings` | [Settings](@ref) | `name`, `type`, `region`, `comment`, `value_0`, `value_1`, ... |
| `forData` | [forest data](@ref "Forest and product data") | `parName`, `region`, `forType`, `freeDim`, `value_0`, `value_1`, ... |
| `prodData` | [product data](@ref "Forest and product data") | `parName`, `region`, `prod`, `freeDim`, `value_0`, `value_1`, ... |
| `regions` | regions | `regId`, `regSName`, `regLName`, `regLevel`, `parRegId`, `isResidual` |
| `forTypes` | forest types | `forTypeId`, `forLabel`, `memType`, `forLayer`, `ereditatedFrom` |
| `forToProd` | products obtainable from each forest type and diameter class | `product`, `forType`, `dClass`, `maxYears`, `share` |
| `reclRules` | from land cover types to forest types | `regID`, `forTypeIn`, `forTypeOut`, `coeff` |
| `pathRules` | mortality due to the pathogens | `forType`, `dClass`, `path_name`, `pres_min`, `year_0`, `year_1`, ... |
| `meta` | description of the data (not read by the model) | |

## Scenarios

A scenario only contains what is different from the default data. To add one:

1. add a row to the `scenarios` sheet, with its name (`id`) and the names of its override sheets (leave empty those not needed);
2. create these sheets, with the same columns as the default ones and **only the rows that change**.

For example, a scenario with exploitation costs of 20 €/m³ from 2015 has `myScenario_prodData` in the column `prodDataTable`, and this sheet:

| parName | region | prod | freeDim | value\_0 | value\_1 | value\_2 | value\_3 | value\_4 |
|:---|:---|:---|:---|:---|:---|:---|:---|:---|
| expcost | 11000 | | | 0 | 0 | 0 | 0 | 20 |

How the override works:

- **Settings, forest and product data, pathogen rules:** a row replaces the default one with the same keys (name, region and the other
  dimensions), with all its values; otherwise it is added.
- **`forToProd`:** the table of the scenario replaces the whole default one.
- **Settings in a csv file:** they can be in a `;`-separated file instead of a sheet (column `settingFile`, with the path relative to the
  input file), not in both.

Scenarios can also be in different input files, as the file is an argument of `runModel`.

## Time

The values `value_0`, `value_1`, ... are those of the initial year (`initialYear`, 2011 in the reference data), of the next one, and so on. After the last
value given, the last one is used: for a constant, give only `value_0`. Don't leave empty cells between two values: they
are skipped, and the following values would move to the previous years.

The market is simulated from `initialOptYear` (2013), for `simulationYears` years. The years before are used to initialise the model.

## Regions

Regions have three levels: world (0), countries (1) and sub-national regions (2). The model works with level-2 regions, but data can be
given at any level: with `applyOverriding`, those of the world or of a country are copied to all their regions, **except those
which have their own value**. An elasticity, for example, can be given for France (11000) and changed only for one region. The same holds for the settings.

This happens after the override of the scenario: a value of the scenario for France doesn't replace the regional values of the default data.

Regions with `isResidual` are not modelled. The region 99999 (rest of the world) has the world prices.

## Forest types and products

`memType` of a forest type is 1 for the types used only to read the land cover, 2 for those of the model, 3 for
the spatially explicit ones (see [Spatial data](@ref)). `ereditatedFrom` is the land cover type from which the type comes. `reclRules` gives, by
region, the share of the area of each land cover type that becomes each forest type.

`forToProd` lists the primary products obtainable from each forest type and diameter class. A combination that is not listed is not possible.

- `maxYears`: for how many years dead timber is usable for the product;
- `share`: share of the volume usable for the product (1 if the column or the value is missing). In the mixed types of the reference data
  hardwood and softwood roundwood have 0.5 each, while pulpwood can use the whole volume.

## Cached tables

`forData` and `prodData` are the largest tables. If `cachedInput/forData.csv` or `cachedInput/prodData.csv` exist (`;`-separated,
with the same columns), they are read **instead of** the sheet.

!!! warning
    Remember to update or remove these files when you change the sheets: the model only says in the log that it is using them.

## Debug mode

With `debugFlag` only the regions and products of the settings `debugRegions`, `debugPriProducts` and `debugSecProducts` are modelled. It is
a quick way to test a change: the `debug` scenario of the reference file does this, with the most detailed output (`outputLevel` 25).
