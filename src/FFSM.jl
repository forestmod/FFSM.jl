"""
    FFSM

Julia port of FFSM++ (Forest Sector Simulator), console version.

Run a scenario with `runModel("data/ffsmInput.ods", "scenarioName")`, or from the command line with
`julia -e 'using FFSM; exit(FFSM.main(ARGS))' -- -s scenarioName` (or `julia --project=<package folder> ffsm.jl -s scenarioName`
from a clone of the repository). `copyExampleData("data")` copies the reference data of the package (France) to start
a new project.
"""
module FFSM

using Printf, Dates, Random
using StableRNGs: StableRNG
using Distributions: Normal, truncated
using EzXML, ZipArchives
using JuMP, Ipopt
import Zlib_jll

export runModel, copyExampleData

include("utils.jl")
include("rng.jl")
include("odsreader.jl")
include("datamap.jl")
include("modeldata.jl")
include("gis.jl")
include("carbon.jl")
include("market.jl")
include("core.jl")
include("output.jl")
include("run.jl")

end # module
