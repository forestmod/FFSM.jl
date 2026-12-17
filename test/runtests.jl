# Tests of FFSM. Run with:  julia --project=. -e 'using Pkg; Pkg.test()'
#
# 1. unit tests of the helpers, a short run of the debug scenario and the random seeding (this file);
# 2. scenario tests (all the t_* scenarios, each run once), on an input file built from test/data/ffsmInput.ods:
#    behaviour_tests.jl, direction and magnitude of the effect of each scenario, accounting identities.
#
# Environment variables:
#    FFSM_SKIP_SCENARIOS=1  skip the scenario tests (only the unit tests and the short runs)
#    FFSM_TESTS=t_a,t_b     run only these scenarios
# See docs/src/development/tests.md.

using Test, FFSM
using FFSM: getMaxPos, getMinPos, createCombinationsVector, fmtg, s2i, s2d, getForData, getProdData, DIAM_ALL,
             DataMap, mapinsert!, prefixValues, truncatedNormalDraw
using StableRNGs: StableRNG

@testset "Helpers" begin
    # std::minmax_element: max is the last of the largest elements, min the first of the smallest
    @test getMaxPos([1.0, 3.0, 3.0, 2.0]) == 3
    @test getMinPos([2.0, 1.0, 1.0]) == 2
    @test createCombinationsVector(2) == [Int[], [1], [2], [1, 2]]
    @test fmtg(0.000123456789) == "0.000123457"
    @test fmtg(1.0e7) == "1e+07"
    @test s2i("10.5") == 10 && s2i("abc") == 0
    @test s2d("2.5e3") == 2500.0
    dm = DataMap()
    mapinsert!(dm, "a#1#p##", [1.0])
    mapinsert!(dm, "a#1#p#x#", [2.0])
    mapinsert!(dm, "a#1#p2##", [4.0])
    @test sum(first.(prefixValues(dm, "a#1#p#"))) == 3.0
    # truncated normal: within the bounds; with σ = 0 the mean, also on a bound (Distributions never ends there)
    @test all(0 <= truncatedNormalDraw(StableRNG(1), 0.1, 0.5, 0.0, 1.0) <= 1 for _ in 1:1000)
    @test truncatedNormalDraw(StableRNG(1), 0.0, 0.0, 0.0, 1.0) == 0.0
    @test truncatedNormalDraw(StableRNG(1), 1.0, 0.0, 0.0, 1.0) == 1.0

    # net price of the supply: without exploitation costs the plain difference, with them never zero or negative
    net(pc, cost) = FFSM.netSupplyPrice(pc, 1.0, cost)
    @test net(100.0, 0.0) == 99.0 && net(0.5, 0.0) == -0.5
    @test net(100.0, 20.0) ≈ 79.0 rtol = 1e-5
    @test all(0 < net(pc, 20.0) < 0.03 for pc in (0.0, 10.0, 21.0))          # price lower than, or equal to, the costs
    @test issorted([net(pc, 20.0) for pc in 0.0:0.5:100.0])
    # price expected by the forest owners: with a constant policy and world price, the policy multiplies it once for any type of expectations
    price(pol, polFut, pwFut, e) = FFSM._computeExpectedPrice(100.0, 60.0, pwFut, pol, polFut, 1.2, 0.6, e)
    @test all(price(pol, pol, 60.0, e) ≈ pol * (100.0 * 1.2 + 60.0 * 0.6) / 1.8 for pol in (0.8, 1.0, 1.2), e in (0.0, 0.5, 1.0))
    @test price(1.2, 1.0, 90.0, 1.0) ≈ 1.5 * price(1.0, 1.0, 60.0, 0.0)      # full expectations: only the future policy and price
    @test price(1.2, 1.0, 90.0, 0.0) ≈ 1.2 * price(1.0, 1.0, 60.0, 0.0)      # adaptive expectations: only the current ones
    # actual volume by unit of composite supply: the same as from the quantities, at any supply level
    let pl = 80.0, pw = 60.0, t1 = 0.3, eta = -2.0
        for sl in (5.0, 1e-6)
            sa = sl * ((t1 * pl) / ((1 - t1) * pw))^eta
            sc = (t1 * sa^((eta - 1) / eta) + (1 - t1) * sl^((eta - 1) / eta))^(eta / (eta - 1))
            @test FFSM.volumeByCompositeSupply(pl, pw, t1, eta) ≈ (sl + sa) / sc
        end
    end
end

@testset "Map images" begin
    # a 3x2 integer layer: every pixel, including the last row/column, is painted with its legend colour
    G = FFSM.Gis()
    G.xNPixels, G.yNPixels, G.xyNPixels = 3, 2, 6
    G.subXL, G.subXR, G.subYT, G.subYB = 0, 2, 0, 1
    L = FFSM.Layer("t", "t", true, true, "", true, [FFSM.LegendItem(1, "one", 10, 20, 30, 1, 1)])
    G.values["t"] = [1.0, 1.0, 1.0, 1.0, 1.0, G.noValue]
    img = FFSM.layerImage(G, L)
    @test size(img) == (3, 3, 2)
    @test img[:, 3, 1] == [10, 20, 30] && img[:, 1, 2] == [10, 20, 30]   # last column / last row painted
    @test img[:, 3, 2] == [255, 255, 255]                                 # no-value pixel stays white
end

@testset "Spatio-temporal layer look-up" begin
    # the layer of a year is the last one of the series up to that year; none before the first year of the
    # series, even when that layer is the first key of the whole (sorted) layer map (bug fixed in C++ too)
    G = FFSM.Gis()
    for k in ("additionalMortality#Fut_Con#20#2016", "additionalMortality#Fut_Con#20#2017", "avalCoef###")
        G.values[k] = [1.0]
        push!(G.sortedKeys, k)
    end
    G.keysSorted = false
    @test FFSM._stResolve(G, "additionalMortality#Fut_Con#20#2014") === nothing
    @test FFSM._stResolve(G, "additionalMortality#Fut_Con#20#2016") == "additionalMortality#Fut_Con#20#2016"
    @test FFSM._stResolve(G, "additionalMortality#Fut_Con#20#2030") == "additionalMortality#Fut_Con#20#2017"
    @test FFSM._stResolve(G, "additionalMortality#Fut_Con#30#2016") === nothing
    @test FFSM._stResolve(FFSM.Gis(), "avalCoef###2016") === nothing        # empty layer map
end

@testset "Short runs of the debug scenario" begin
    # on a copy of the reference data (the package folder can be read-only, and the runs write their outputs)
    inputFile = copyExampleData(joinpath(mktempdir(; prefix = "ffsm_debug_"), "data"))
    @test !isdir(joinpath(dirname(inputFile), "gis", "tests")) && isdir(joinpath(dirname(inputFile), "output", "results"))
    run(settings...) = runModel(inputFile, "debug"; settings = Dict{String,Any}("simulationYears" => 1, "outputLevel" => 0, settings...))
    expTypes(m) = [px.expType for px in m.GIS.pxVector if px.l2region !== nothing]
    m = run()
    # the expectation types are bounded to [0, 1], also with a large coefficient of variation
    mcv = run("expType_cv" => 1.0, "expTypePrices_cv" => 1.0)
    @test all(0 <= px.expType <= 1 && 0 <= px.expTypePrices <= 1 for px in mcv.GIS.pxVector if px.l2region !== nothing)
    @test getForData(m, "vol", 11001, "Fut_Feu", DIAM_ALL, 2013) > 0
    @test getProdData(m, "pl", 11002, "softWSawnW", 2013) > 0

    # time series bounds: setting a value before the initial year is an error (was an infinite loop in C++)
    v = [1.0, 2.0]
    FFSM.setTimedData!(m, 3.0, v, 2013)
    @test v == [1.0, 2.0, 3.0]
    @test_throws FFSM.FFSMCriticalError FFSM.setTimedData!(m, 3.0, v, 2010)
    # reading a year before the initial year: the first value (with a warning), after the last year: the last one
    @test FFSM.getTimedData(m, v, 2005) == 1.0
    @test FFSM.getTimedData(m, v, 2030) == 3.0

    # optional product data: value of the product, else the one with an empty product (all the products), else 0
    optData(p) = FFSM.getOptionalProdData(m, "tOpt", 11001, p)
    @test optData("hardWRoundW") == 0.0
    mapinsert!(m.MD.prodDataMap, FFSM.makeKeyProdData("tOpt", 11001, "", ""), [20.0])
    @test optData("hardWRoundW") == optData("pulpWFuelW") == 20.0
    mapinsert!(m.MD.prodDataMap, FFSM.makeKeyProdData("tOpt", 11001, "hardWRoundW", ""), [5.0])
    @test optData("hardWRoundW") == 5.0 && optData("pulpWFuelW") == 20.0

    # forToProd `share`: the timber of a mixed forest type is half hardwood and half softwood, or all pulpwood
    share(ft, ps...) = FFSM.getProdGroupShare(m.MD, collect(String, ps), ft, "50")
    for ft in ("Fut_Mix", "Mel_Mix")
        @test share(ft, "hardWRoundW") == share(ft, "softWRoundW") == 0.5
        @test share(ft, "hardWRoundW", "softWRoundW") == share(ft, "pulpWFuelW") == share(ft, "hardWRoundW", "pulpWFuelW") == 1.0
    end
    @test share("Fut_Con", "softWRoundW") == 1.0 && share("Fut_Con", "hardWRoundW") == 0.0
    # its value is the mean of the two prices, if higher than the one of the pulpwood
    @test all(FFSM.shareWeightedTimberValue([60.0, 100.0, 20.0], [0.5, 0.5, 1.0]) .≈ (80.0, 1.0))
    @test all(FFSM.shareWeightedTimberValue([60.0, 100.0, 70.0], [0.5, 0.5, 1.0]) .≈ (85.0, 1.0))

    # selling dead timber: it leaves the dead biomass pool and emits as the harvesting of alive trees (forest operations)
    key = (m.SCD.year, 11001, "Fut_Con")
    pool0 = get(m.CBAL.deathBiomassInventory, key, 0.0)
    em0 = FFSM.getCumSavedEmissions(m, 11001, FFSM.EM_FOROP)
    stock0 = FFSM.getStock(m, 11001, FFSM.STOCK_INV)
    FFSM.registerDeathTimberSale!(m, 2.0, 11001, "Fut_Con")
    @test m.CBAL.deathBiomassInventory[key] ≈ pool0 - 2.0
    @test FFSM.getCumSavedEmissions(m, 11001, FFSM.EM_FOROP) ≈ em0 - getForData(m, "forOperEmissions", 11001, "Fut_Con", "") * 2.0 / 1000
    @test FFSM.getStock(m, 11001, FFSM.STOCK_INV) ≈ stock0 - getForData(m, "co2content_inventory", 11001, "Fut_Con", "") * 2.0 / 1000

    # random seeding: the same randomSeed gives the same run, another randomSeed or newRandomSeed a different one
    m2 = run()
    @test expTypes(m2) == expTypes(m)
    @test getProdData(m2, "pl", 11002, "softWSawnW", 2013) == getProdData(m, "pl", 11002, "softWSawnW", 2013)
    m7 = run("randomSeed" => 7)
    @test expTypes(m7) != expTypes(m)
    mn = run("newRandomSeed" => true)
    @test expTypes(mn) != expTypes(m)
    @test startswith(mn.scenarioName, "debug_")

    # initialRandomShuffle: every layer read from file is a permutation of the original one, with the same no-data mask
    ms = run("initialRandomShuffle" => true)
    for layer in ("dtm", "regLev_2", "avalCoef###")
        a, b = m.GIS.values[layer], ms.GIS.values[layer]
        @test (a .== m.GIS.noValue) == (b .== ms.GIS.noValue)
        @test sort(a) == sort(b)
        @test a != b
    end
    # same seed: same permutation at every run
    ms2 = run("initialRandomShuffle" => true)
    @test ms.GIS.values["regLev_2"] == ms2.GIS.values["regLev_2"]
end

if get(ENV, "FFSM_SKIP_SCENARIOS", "0") != "1"
    include("common.jl")
    include("behaviour_tests.jl")
end
