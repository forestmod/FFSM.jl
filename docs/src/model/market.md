# Market module

Every year the market module finds the equilibrium of the wood products in all the regions at the same time: the quantities and prices for which supply equals demand, trade between regions brings no
further profit, and the harvest doesn't exceed the available timber. The equations are in [`FFSM.buildMarketModel`](@ref), a [JuMP](https://jump.dev) model solved with
[Ipopt](https://coin-or.github.io/Ipopt/); the name of each constraint (e.g. `mkeq5`) is the one of the previous versions of the model.

## Products and variables

**Primary products** ``p`` (hardwood and softwood roundwood, pulpwood and fuelwood) come from the forest, and are sold to the national industry or exported. **Transformed
products** ``s`` (sawnwood, plywood, panels...) are made from them, and compete with imported ones. ``r`` is the region.

| Symbol | Name | Meaning |
|:---|:---|:---|
| ``pl`` | `pl` | local price |
| ``sl, dl`` | `sl`, `dl` | local supply and demand |
| ``sa`` | `sa` | exports of primary products |
| ``da`` | `da` | imports of transformed products |
| ``rt_{r,r'}`` | `rt` | trade from region ``r`` to ``r'`` |
| ``sc, dc`` | `sc`, `dc` | composite supply and demand |
| ``pc`` | `pc` | composite price |
| ``pw`` | `pl` of region 99999 | world price (exogenous) |

Local and foreign products are similar but not identical (Armington assumption). The producer sells a *composite* of local supply and exports, and the consumer buys a *composite* of local and imported products, with a given
elasticity of substitution.

!!! warning "Composite quantities are not m³"
    ``sc`` and ``dc`` are index numbers, and ``pc`` is the price of one unit of this index. Only their product is meaningful:
    ``pc \cdot sc = pl \cdot sl + pw \cdot sa``. With the reference data the ratio between m³ and composite units goes from 2 to more than 400 according to the region and product. For physical quantities and
    prices use `st` (``= sl + sa``) and `pw` (average price).

## Supply of primary products

The composite supply depends on the price net of the costs (`mkeq5`):

```math
sc_{rp} = ff_{rp} \, \left( pc_{rp} - \omega_p \, P^c_r - c_{rp} \right)^{\sigma_{rp}}
```

- ``\sigma``: price elasticity (`sigma`);
- ``\omega P^c``: cost of the carbon emitted by the harvest. ``\omega`` is the CO₂ content of the product (`co2content_products`, in t/m³) and ``P^c`` the carbon price times the interest rate;
- ``c``: [exploitation costs](@ref "Exploitation costs"), zero by default.

The producer shares it between the local market and the exports (`mkeq24`, `mkeq8`, `mkeq14`), with elasticity of transformation ``\eta`` (`eta`, negative):

```math
\begin{aligned}
sc &= \left( t_1 \, sa^{\frac{\eta-1}{\eta}} + (1-t_1) \, sl^{\frac{\eta-1}{\eta}} \right)^{\frac{\eta}{\eta-1}} \\
\frac{sa}{sl} &= \left( \frac{t_1 \, pl}{(1-t_1) \, pw} \right)^{\eta} \\
pc \, sc &= pl \, sl + pw \, sa
\end{aligned}
```

### Yearly calibration

The coefficient ``ff`` is computed again every year, so that the supply starts from the one of the previous year and moves with the available timber:

```math
ff_t = sc_{t-1} \, \Big[ \left( pc_{t-1} - \omega P^c_{t-1} - c_{t-1} \right) \tau_{t-1} \Big]^{-\sigma}
\left( \frac{in_t}{in_{t-1}} \right)^{\gamma} \left( \frac{in^d_t}{in^d_{t-1}} \right)^{\gamma_d} \tau_t^{\,\sigma}
```

- ``in``: alive timber available for the product, and ``in^d`` usable dead timber (not lower than a share `minShareDeathIn` of the initial ``in``);
- ``\gamma`` and ``\gamma_d``: elasticities, with different values for increases and decreases (`gamma_incr`, `gamma_decr`, `gamma_d_incr`, `gamma_d_decr`);
- ``\tau``: supply policy (`pol_mktDirInt_s`).

!!! note "After a disturbance"
    If the elasticity to the decreases of dead timber is higher than the one to the increases, as in the reference data (2 and 0.5), the supply at the end of a windstorm falls
    more than it had increased, and it doesn't come back to the initial level by itself. Keep it in mind when you simulate large storms.

### Exploitation costs

`expcost` is given in **€ per m³ of actual supply**, by region and product (an empty product means all the primary products). As the supply function works by composite unit, the cost is converted every year:

```math
c = \text{expcost} \cdot \frac{sl + sa}{sc}
\qquad\text{with}\qquad
\frac{sl + sa}{sc} = \frac{1 + \rho}{\left( t_1 \, \rho^{\frac{\eta-1}{\eta}} + 1 - t_1 \right)^{\frac{\eta}{\eta-1}}},
\quad
\rho = \left( \frac{t_1 \, pl_{t-1}}{(1-t_1) \, pw_t} \right)^{\eta}
```

The ratio ``\rho = sa/sl`` comes from the local prices of the previous year, so ``c`` is a constant for the solver. The approximation is good: in the tests the error is below 0.2%, and up to 4% in the year in which a cost is introduced.

- **If the price doesn't cover the costs**, the supply of the product goes almost to zero. The net price in the supply function is a smooth version of ``\max(\text{net price},\, 0.001 \, c)``, to keep the function defined and differentiable for the solver.
  The supply recovers when the price increases or the costs decrease.
- **A cost constant from the first year** doesn't reduce the initial supply: the observed one is assumed to already include it, and the cost makes it more elastic to the price. If it is higher than the observed price, the supply starts close to zero, with a
  warning. To study an increase of the costs, let them change over time.
- The costs also reduce the expected returns of the forest owners ([Management module](@ref)) and the producers' surplus.

## Demand of transformed products

Symmetrically, with price elasticity ``\sigma < 0`` (`mkeq6`):

```math
dc_{rs} = gg_{rs} \, (pc_{rs} \, \delta_{rs})^{\sigma_{rs}} \prod_{s' \neq s}
\left( \frac{pc_{rs} \delta_{rs} \,/\, pc_{rs'} \delta_{rs'}}{\left[ pc_{rs} \delta_{rs} \,/\, pc_{rs'} \delta_{rs'} \right]_{t-1}} \right)^{\epsilon_{ss'}} + \bar{d}_{rs}
```

- ``gg_t = dc_{t-1} \, (pc_{t-1} \, \delta_{t-1})^{-\sigma}``, computed again every year;
- ``\delta``: demand policy (`pol_mktDirInt_d`);
- ``\epsilon``: elasticity of substitution among products, also with the exogenous ones as the fossil fuels (`es_d`), for which the policy isn't applied;
- ``\bar{d}``: additional exogenous demand (`additionalDemand`). As the demand is calibrated every year on the previous one, an additional demand given in a single year has effects also in the following years.

The shares of local and imported products follow the same equations of the supply, with ``q_1`` and ``\psi`` (`psi`) instead of ``t_1`` and ``\eta`` (`mkeq23`, `mkeq7`, `mkeq13`).

## Transformation and trade

| Constraint | Meaning |
|:---|:---|
| `mkeq2`, `mkeq3` | balance of each product in each region: demand = supply + trade received − trade sent (+ residuals of other products) |
| `mkeq4` | primary products needed by the industry: ``dl_p = \sum_s a_{ps} \, sl_s`` |
| `mkeq17` | production within the capacity ``k``, which starts from `k1` times the observed production and grows at the rate `g1` |
| `mkeq25` | no extra profit for the industry: ``pl_s \le \sum_p a_{ps} \, pl_p + m_s`` |
| `mkeq26` | no extra profit for the transport: ``pl_{r'} - pl_r \le ct_{r,r'}`` |
| `resbounds` | for each *combination* of primary products, supply within the available timber |

The bounds are on the combinations of products, not on the single ones, because the same tree can give different products: the sum of hardwood roundwood and pulpwood can't exceed the timber
usable for at least one of the two.

The objective function is the total welfare: surpluses of consumers, producers, transport and industry ([Samuelson spatial price equilibrium](@ref "Publications")).

## Policies

| Parameter | Policy | No policy | Subsidy | Tax |
|:---|:---|:---|:---|:---|
| `pol_mktDirInt_s` | on the supply of primary products | 1 | > 1 | < 1 |
| `pol_mktDirInt_d` | on the demand of transformed products | 1 | < 1 | > 1 |
| `pol_trSub` | on the costs of transformation | 1 | < 1 | > 1 |
| `pol_tcSub` | on the costs of transport | 1 | < 1 | > 1 |
| `pol_fiSub` | on the costs of forest investments | 1 | < 1 | > 1 |
| `pol_mktStr_s`, `pol_mktStr_d` | on the structure of the market (``t_1`` and ``q_1``) | 1 | | |

`carbonPrice` is the price of carbon, in € per tonne of CO₂.

## After the solution

The supply is first satisfied with the usable dead timber, starting from the most recent and from the largest trees, as long as it is usable for the product (`maxYears` of the `forToProd` sheet). The rest
is harvested (`st_fromHarv`) and goes to the [Forest dynamics](@ref). `supply_fromForestShare` removes the part of the supply that doesn't come from forests.

If the solver doesn't find the solution, the problem is solved again with the options in [`FFSM.FALLBACK_OPTIONS`](@ref).

## Initial year

In the year before the first optimisation ([`FFSM.initMarketModule!`](@ref)) supply, imports, exports and prices of the primary products are observed. The others are computed, without
time index:

```math
\begin{aligned}
pl_{s} &= \sum_p a_{ps} \, pl_{p} + m_{s} \, \text{pol\_trSub}_{s} &
dl_{p} &= \sum_s a_{ps} \, sl_{s} \\
q_{1} &= \frac{1}{1 + \left( \frac{dl}{da} \right)^{1/\psi} \frac{pl}{pw}} &
t_{1} &= \frac{1}{1 + \left( \frac{sl}{sa} \right)^{1/\eta} \frac{pl}{pw}}
\end{aligned}
```

Composite quantities and prices follow from the equations above. ``q_1`` and ``t_1`` then stay constant, unless changed by the policies on the structure of the market:
``t_1' = \min(1,\, (t_1 - 0.5) \cdot \text{pol\_mktStr\_s} + 0.5)``.
