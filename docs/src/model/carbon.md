# Carbon balance of the sector

The carbon balance is computed after the other modules, from their results: it doesn't change the simulation. It is the only part of the model that looks back: each stock is the
sum of what entered in the last decades, reduced by the decay. The code is in the [Carbon](@ref) page of the reference manual. All the values are in Mt of CO₂.

## Stocks

| Stock | Content | Data |
|:---|:---|:---|
| `STOCK_INV` | alive trees, and dead trees still in the forest | `co2content_inventory`, `avgLive_deathBiomass_inventory` |
| `STOCK_EXTRA` | branches, roots and other non-inventoried biomass, of alive, dead and harvested trees | `extraBiomass_ratio`, `co2content_extra`, `avgLive_deathBiomass_extra` |
| `STOCK_PRODUCTS` | wood products in use: transformed products and exported primary ones | `co2content_products`, `avgLife_products` |

What remains after ``n`` years follows an exponential decay, with half life ``L``:

```math
S_n = S_0 \; e^{- \frac{\ln 2}{L} n}
```

As what entered before the simulation isn't known, mortality and products of the first years are assumed for each of the previous 100 years.

When dead timber is sold, it leaves the dead biomass and is counted in the products.

## Emissions

They are cumulated from the start of the simulation, as avoided emissions:

| Item | Content | Data |
|:---|:---|:---|
| `EM_MATSUB` | use of wood instead of other materials, when the product is made | `co2sub_material` |
| `EM_ENSUB` | energy from the products at the end of their life, for the share that is burnt | `co2sub_energy`, `eol2e_share` |
| `EM_FOROP` | forest operations, and transport between regions (negative: they are emissions) | `forOperEmissions`, `transportEmissionsCoeff`, `dist` |
