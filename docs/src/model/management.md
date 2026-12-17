# Management module

In each pixel, after the harvest, the owner decides which forest type to plant. The code is in [`FFSM.runManagementModule!`](@ref).

## Expected returns

For each forest type ``j`` and each diameter class ``u`` at which the trees could be cut, the owner computes the yearly value of cutting after ``T_u`` years:

```math
R_{ju} = f_u \; v_{ju} \; vHa_{ju} \; \frac{i}{(1+i)^{T_u} - 1}
```

with the volume per hectare ``vHa`` and the age ``T_u`` expected by the owner (see [Volume per hectare and survival](@ref)), the interest rate ``i`` (`ir`) and the share of final harvest ``f_u`` (`finalHarvestFlag`).
The best class gives the expected return ``R_j = \max_u R_{ju}`` and the rotation.

### Value of the timber

``v_{ju}`` is the value of one m³: the volume is allocated to the primary products from the most valuable one, each up to its `share` in the `forToProd` sheet. Products with a negative value aren't used.

The expected price of a product is the average of local and export prices, weighted by the quantities, minus the [exploitation costs](@ref "Exploitation costs"):

```math
p^e = \frac{(1-e)\,(pl \, sl + pw_t \, sa) + e \left( pl \, \frac{pw_{t+T}}{pw_t} \, sl + pw_{t+T} \, sa \right)}{sl + sa} - \text{expcost}^e
```

With price expectations ``e`` (`expTypePrices`) equal to 0 the owner uses the current prices; with 1, the local price is assumed to follow the world price ``pw_{t+T}`` of the scenario at the time of the harvest. The same holds for the costs.

The supply policy `pol_mktDirInt_s` multiplies each of these prices: ``pl`` and ``pw_t`` by the current policy, ``pw_{t+T}`` by the one at the time of the harvest. With a constant policy,
the expected price (before the costs) is then exactly the one without policy times `pol_mktDirInt_s`.

### Risk aversion

With `heterogeneousRiskAversion` the return is reduced by the risk of losing the trees before the harvest, according to the risk aversion ``ra`` of the owner:

```math
R'_j = R_j \, \left[ 1 - ra \, (1 - alive_j) \right]
```

where ``alive_j`` is the expected share of trees alive at the end of the rotation.

### Carbon payments

With `flagHartman` the owners are also paid for the carbon stored in the forest, compared to a reference, at the price `carbonPrice`:

- `NONE`: no payments;
- `EXO`: the reference is in the data (`carbonRef`, zero by default);
- `ENDO`: the reference is the carbon of the best choice without payments.

The yearly payment is the carbon price, times the interest rate, times the difference between the two stocks. At the harvest there is also a payment for the part of the carbon of the timber
that stays stored in long-term products (`pickling`, zero by default): `pickling` × carbon price × CO₂ content (`co2content_inventory`) × volume sold. The rotation and the forest type are then those with the best sum of timber and carbon.

## Allocation of the regeneration area

The **managed** share `mr` of the harvested area goes to the forest type with the highest value, net of the costs to change forest type:

```math
\max_{j'} \; \frac{R'_{j'}}{i} - \text{invTransCost}_{j j'} \, \text{pol\_fiSub}_{j j'}
```

where ``j`` is the harvested type. The rest regenerates **naturally** (`natRegAllocation`):

- `replanting`: on the same forest type. Where a pathogen increases the mortality of the young trees, a part goes to the other forest types with the same parent;
- `pp`: among the forest types, according to their probability of presence (`freq`, or `freq_norm` with `rescaleFrequencies`).

The regeneration area of each year is stored, and comes back as volume after ``tp_0`` years (see [Regeneration](@ref)). The matrix `deltaArea` of each pixel has the areas moved from one forest type to another.

The output has the regional average of the expected returns (`expReturns`) and their sum over the forest area (`sumExpReturns`).
