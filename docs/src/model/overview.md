# Structure of the model

The model is recursive: each year it solves the market on the forest resources available, updates the forests with the resulting harvest, and lets the forest
owners decide what to plant. The result is the state for the next year.

![Flow of information between the modules of the model](../assets/ffsmflowchart.png)

## Spatial scales

| Scale | Where it is used |
|:---|:---|
| Pixel (8 km × 8 km for France) | forest dynamics, decisions of the forest owners |
| Region (level 2) | markets, supply, demand, prices, carbon balance |
| Country (level 1) | the regions of the same country trade with each other |
| World | exogenous prices of the international trade |

The timber available in a region is the sum over its pixels, and the harvest decided by the market is shared among the pixels in proportion to their
available volume.

The forests of a pixel are described by **forest type** (species group and structure) and **diameter class**. The first class (`0`) has the trees
too small to be inventoried: it has an area, but no volume.

## The year

[`runSimulationYear!`](@ref FFSM.runSimulationYear!) does, in this order:

| Step | Function | Description |
|:---|:---|:---|
| 1. Start | [`FFSM.resetPixelValues!`](@ref), [`FFSM.cachePixelExogenousData!`](@ref) | the state becomes the one of the previous year; growth, mortality and their multipliers are read |
| 2. Inventory | [`FFSM.computeInventary!`](@ref) | timber available by product |
| 3. Market | [`FFSM.runMarketModule!`](@ref) | prices, supply, demand, trade: see [Market module](@ref) |
| 4. Growth conditions | [`FFSM.computeCumulativeData!`](@ref) | volume per hectare and survival by age, current and expected |
| 5. Forest dynamics | [`FFSM.runBiologicalModule!`](@ref) | harvest, mortality, growth, regeneration: see [Forest dynamics](@ref) |
| 6. Management | [`FFSM.runManagementModule!`](@ref) | allocation of the regeneration area: see [Management module](@ref) |
| 7. Sums | [`FFSM.sumRegionalForData!`](@ref) | from the pixels to the regions, and maps |
| 8. Balances | [`FFSM.registerCarbonEvents!`](@ref), [`FFSM.computeEconomicBalances!`](@ref) | [carbon](@ref "Carbon balance of the sector"), surpluses and policies |
| 9. Output | [`FFSM.printOutput!`](@ref) | see [Output data](@ref) |

## The first years

With the reference data the simulation starts in 2011, but the first market is in 2013:

- **2011**: the regional volumes of the forest inventory are shared among the pixels, in proportion to their area of each forest type;
- **2012**: the initial areas by diameter class are computed, and the forest dynamics and management run with the observed supply. The observed prices and quantities
  initialise the market ([Initial year](@ref));
- **from 2013** (`initialOptYear`): complete simulation.

## Expectations and differences among owners

Each pixel is managed by a different owner. At the start of the simulation the following are drawn for each pixel, and don't change afterwards:

- the **expectations** on forest dynamics (`expType`) and on prices (`expTypePrices`): 0 is an owner who thinks that the current conditions will continue, 1 an owner who
  knows the future ones of the scenario, with all the values in between;
- the **risk aversion**, towards the risk of losing the trees before the harvest;
- the **growth**: a multiplier of the time of passage of each forest type, for the variability of the productivity in the region.

The distributions are set by the [Settings](@ref) of the management module and by the data `agr` and `sStDev`.
