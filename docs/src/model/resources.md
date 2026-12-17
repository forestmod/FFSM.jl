# Forest dynamics

The module updates, in each pixel and for each forest type, the volume ``V_u`` [Mm³] and the area ``A_u`` [ha] of each diameter class ``u``. Trees grow passing from one class to
the next, as in the models based on the *time of passage*. The code is in [`FFSM.runBiologicalModule!`](@ref).

## Parameters

| Symbol | Name | Meaning |
|:---|:---|:---|
| ``tp_u`` | `tp` | years to pass to the next class |
| ``\beta_u`` | `betaCoef` | volume after the passage, for each m³ of the previous class |
| ``m_u`` | `mortCoef` | yearly mortality |
| ``m^a_u`` | `additionalMortality` (layers) | additional mortality, e.g. windstorms |
| ``h_0`` | `entryVolHa` | volume per hectare [m³/ha] when entering the first productive class |
| ``\alpha`` | `avalCoef` (layers) | share of the volume available for harvest |

Each one is multiplied by its multiplier (`tp_multiplier`, `mortCoef_multiplier`, `betaCoef_multiplier`, `additionalMortality_multiplier`), by region or pixel, which describe the climate scenario.

## Harvest

The harvest rate of a forest type and diameter class is the same in the whole region, and it is the sum over the primary products that can be obtained from it:

```math
h_u = \min\left(1, \; \sum_p \text{share}_{pu} \, \frac{\text{st\_fromHarv}_p}{in_p} \right)
\qquad hV_u = h_u \, \alpha \, V_{u,t-1}
```

where ``in_p = \sum \text{share}_{pu} \, \alpha \, V_{u,t-1}`` is the timber available for the product in the region.

## Volumes

For the first productive class, then for the others:

```math
\begin{aligned}
V_{1,t} &= \max\left(0,\; 1 - \tfrac{1}{tp_1} - m_1 - m^a_1\right) V_{1,t-1} + vReg_t \\
V_{u,t} &= \max\left(0,\; \left(1 - \tfrac{1}{tp_u} - m_u - m^a_u\right) V_{u,t-1} - hV_u + \tfrac{1}{tp_{u-1}} \, \beta_u \, V_{u-1,t-1} \right)
\end{aligned}
```

The last class has no passage to the next one. The harvest isn't removed from the first productive class: in the reference data no product can be obtained from it.

## Areas

A part of the harvest is a thinning, and doesn't free the area: `finalHarvestFlag` ``f_u`` is the share of final harvest.

```math
A_{u,t} = \max\left(0,\; A_{u,t-1} - \tfrac{1}{tp_u} A_{u,t-1} + \tfrac{1}{tp_{u-1}} A_{u-1,t-1} - hA_u \right)
\qquad hA_u = f_u \, \frac{hV_u}{V_{u,t-1}} \, A_{u,t-1}
```

The harvested area goes to the [Management module](@ref), which decides what is planted: it returns as area of the first class (`0`) of the chosen forest types. With `oldVol2AreaMethod` the harvested area is
computed instead from the volume per hectare.

## Regeneration

The trees planted in year ``t - tp_0`` enter the first productive class in year ``t``, with the volume per hectare ``h_0``:

```math
vReg_t = \min\left( A_{0,t-1}, \; regArea_{t-tp_0} \right) \frac{h_0}{10^6}
```

In the first ``tp_0`` years of the simulation the regeneration areas aren't known yet, and the volumes are those of the `vReg` data. With `regType = fixed` this is so for the whole simulation.

## Mortality

Besides the ordinary and the additional mortality, with `usePathogenModule` there is the one of the pathogens ([`FFSM.getPathMortality`](@ref)), added to ``m_u``. The `pathRules` sheet gives, for a forest type, diameter
class and pathogen, the mortality according to the years since its arrival, where its presence (a spatial layer) is higher than `pres_min`.

With `useDeathTimber`, a share `shareMortalityUsableTimber` of the dead volume can be sold. It is added to the timber available for the market for `maxYears` years, and used before the living trees.

## Volume per hectare and survival

From the same parameters come the conditions of a stand in each diameter class, starting from the plantation ([`FFSM.computeCumulativeData!`](@ref)):

```math
\begin{aligned}
T_u &= \sum_{k<u} tp_k & &\text{age} \\
M_u &= 1 - (1 - m_{u-1})^{tp_{u-1}} & &\text{mortality during the passage} \\
vHa_u &= vHa_{u-1} \, \beta_u \, (1 - M_u) & &\text{volume per hectare, from } h_0 \text{ in the first productive class} \\
alive_u &= alive_{u-1} \, (1 - M_u) & &\text{share of trees alive}
\end{aligned}
```

They are computed with the current parameters and with those expected by the owner of the pixel. The expected values are a mean, with weights ``e`` and ``1-e`` (``e`` is `expType`,
between 0 and 1), of those computed with the parameters of the year in which the trees will be in that class, and with the current ones. With ``e = -1`` they are always those of the initial year.

## Changes of the forest area

`forestAreaChangeMethod` allows an exogenous change of the total area, relative (`forestChangeAreaIncrementsRel`) or in hectares (`forestChangeAreaIncrementsHa`). An increase is added to the regeneration area, a decrease is
subtracted from it: it can't be higher than the harvested area of the year.
