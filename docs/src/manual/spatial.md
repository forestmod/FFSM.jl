# Spatial data

Spatial data are raster layers in ASCII format (GRASS or ArcInfo), all with the same grid. They give the regions, the initial forest area
and, if available, the spatial distribution of growth, mortality and other parameters.

## Layers of the XML file

The setting `gisFilename` gives an XML file with the list of the layers. Those of the reference data (`gis/gis_france.xml`) are:

| Layer | Content | Unit |
|:---|:---|:---|
| `regLev_1`, `regLev_2` | country and region of each pixel (codes of the `regions` sheet) | |
| `forArea_broadL`, `forArea_con`, `forArea_mixedBC` | area of broadleaved, coniferous and mixed forests, from Corine Land Cover 2006 | m² |
| `dtm` | altitude (not used by the model) | m |
| `vol`, `expectedReturns` | layers without file, filled by the model for the maps | Mm³, €/ha/year |

For each layer the file has `name`, `label`, `isInteger`, `readAtStart` (only these are loaded), `dynamicContent` (the layer changes during the simulation, and is
printed every year of `mapsOutYears`), `expandByFt` (one layer by forest type), `dirName` and `fileName`, and the legend for the maps.

## Parameters by pixel

The files of the folder `spatialDataSubfolder`, with the extension `spatialDataFileExtension`, are loaded automatically. The name of a file tells what
it contains:

```
parameter#forestType#diameterClass#year.grd
```

| Parameter | Meaning | Default |
|:---|:---|:---|
| `avalCoef` | share of the volume available for harvest (with `applyAvalCoef`) | an error |
| `tp_multiplier` | multiplier of the time of passage between diameter classes (lower than 1: faster growth) | 1 |
| `mortCoef_multiplier` | multiplier of the ordinary mortality | 1 |
| `betaCoef_multiplier` | multiplier of the volume gain between diameter classes | 1 |
| `additionalMortality` | additional yearly mortality, e.g. of a windstorm | 0 |

Forest type, diameter class and year can be empty, for a value valid for all of them. The `#` are always three: `avalCoef###.grd` is an availability coefficient constant
over time and the same for all the forest types.

For a pixel, the model looks for a layer of the forest type and diameter class, then of the diameter class only, of the forest type only, and then for the general one.
Among the years it takes **the last layer up to the current year**: a layer is valid until the next one. A disturbance in a single year therefore needs a second
layer, with zeros, for the following year:

```
additionalMortality#Fut_Con#30#2016.grd      # the storm
additionalMortality#Fut_Con#30#2017.grd      # zero again
```

Before the first layer, and where the layer has no data, the default value is used.

!!! note "Multipliers from the table"
    The multipliers listed in the setting `modifiersFromTable` are read from the `forData` sheet instead (by region, not by pixel). In the reference data these are
    `tp_multiplier` and `mortCoef_multiplier`: to use the layers, remove them from this setting.

### Pathogens

With `usePathogenModule`, the folder `pathogenExogenousSpreadModelFolder` has the presence of each pathogen by year, computed by another model:

```
pathogen_pp#pathogenName#year.asc
```

The resulting mortality is in the `pathRules` sheet (see [Mortality](@ref)).

### Spatially explicit forest types

With `useSpExplicitForestTypes`, forest types with `memType` 3 are created moving to them, in each pixel, part of the volume [m³] of another type. The
files are in `spExplicitForTypesInputDir`:

```
spInput#vol#newType#originalType#classNumber.asc
```

where `classNumber` is the position of the diameter class (1 is the first productive one).

## Reference system

All the layers must have the grid of the settings `geoNorthEdge`, `geoSouthEdge`, `geoEastEdge`, `geoWestEdge`, `nRows` and `nCols`. A layer with a different one is not read (look
for `has different coordinates` in the log). The one of the reference data is that of the European Environment Agency:

| | |
|:---|:---|
| Projection | Lambert Azimuthal Equal Area, EPSG:3035 (datum ETRS89, ellipsoid GRS80) |
| North, south | 3168000, 1992000 |
| West, east | 2976000, 4512000 |
| Resolution | 8000 m |
| Rows, columns | 147, 192 (28224 cells) |

The header of a GRASS ASCII file has the rows `north:`, `south:`, `east:`, `west:`, `rows:`, `cols:`, and optionally `null:` with the no-data value
(by default the one of the setting `noValue`, -9999).

## Preparing the layers

This is how the layers of the reference data were built, to update them or to make those of another country. It can be done with [QGIS](https://qgis.org) and
[GRASS](https://grass.osgeo.org).

!!! note
    These notes were written for the C++ version of the model, and the links and names of the datasets are those of that time. The format of the layers hasn't changed.

**Setup.** Create a GRASS location with the EPSG code 3035, import the boundaries of the country, set the region to them with the
chosen resolution (e.g. 8000 m), and align the region to the resolution.

**Forest area.** The [Corine Land Cover](https://land.copernicus.eu/en/products/corine-land-cover) polygons of the classes 311 (broadleaved), 312 (coniferous) and 313 (mixed) are rasterised at 20 m, and then summed to
get the area in each 8 km pixel:

```bash
g.region -p res=20
# each 20 m x 20 m cell covered by the class is worth 400 m², the others are null
v.to.rast clc06_311_v out=clc06_311_r20m type=area use=val val=400
v.to.rast clc06_312_v out=clc06_312_r20m type=area use=val val=400
v.to.rast clc06_313_v out=clc06_313_r20m type=area use=val val=400
g.region -p res=8000
# values between 0 and 64000000 m²
r.resamp.stats clc06_311_r20m out=clc06_311_8km_sqm method=sum
r.resamp.stats clc06_312_r20m out=clc06_312_8km_sqm method=sum
r.resamp.stats clc06_313_r20m out=clc06_313_8km_sqm method=sum
```

**Altitude.** From the BD ALTI of the IGN at 1000 m, reprojected from Lambert-93 (EPSG:2154) with `r.proj`. The missing values are filled with
`r.fillnulls input=dtm output=dtm_nonulls`.

**Availability coefficient.** Product of two coefficients, by protected area and by altitude:

| Protected area (IUCN category) | Coefficient | | Altitude | Coefficient |
|:---|:---|:---|:---|:---|
| Ia Strict nature reserve | 0 | | below 500 m | 1 |
| Ib Wilderness area | 0.1 | | 500–1000 m | 0.9 |
| II National park | 0.8 | | 1000–2000 m | 0.7 |
| III Natural monument | 0.1 | | above 2000 m | 0.3 |
| IV Habitat/species management area | 0.1 | | | |
| V Protected landscape | 0.9 | | | |
| VI Sustainable use of natural resources | 0.95 | | | |
| not protected | 1 | | | |

The areas are those of the [CDDA](https://www.eea.europa.eu/en/datahub) database of the European Environment Agency. Where they overlap, the order of priority is Ia, III, IV, Ib, II, V, VI. The complete
GRASS commands are in [avalcoef_grass.sh](../assets/avalcoef_grass.sh).

**Export.** With `r.out.ascii`. Replace the no-data value with the one of the setting `noValue`.

**Statistics by region.** For example, the area of mixed forests in each region:

```bash
r.univar -t map=mixedBC zones=nut_l2_inra2016 separator=comma output=mixedBC_by_region.csv
```
