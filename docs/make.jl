# Builds the documentation of FFSM in docs/build:
#
#   julia --project=docs -e 'using Pkg; Pkg.instantiate()'      # first time only
#   julia --project=docs docs/make.jl
#
# On GitHub Actions it also publishes it in the gh-pages branch (see .github/workflows/Docs.yml).

using Documenter, FFSM

include("input_tables.jl")         # the pages of the settings and parameters, from test/data/ffsmInput.ods
writeInputTables(joinpath(@__DIR__, "src", "generated"))

makedocs(
    sitename = "FFSM.jl",
    modules = [FFSM],
    authors = "Antonello Lobianco and the FFSM team",
    repo = Remotes.GitHub("forestmod", "FFSM.jl"),
    format = Documenter.HTML(
        prettyurls = get(ENV, "CI", "false") == "true",
        canonical = "https://forestmod.github.io/FFSM.jl",
        size_threshold_ignore = ["reference/modeldata.md", "generated/settings.md"],
    ),
    pages = [
        "Home" => "index.md",
        "User guide" => [
            "manual/installation.md",
            "manual/running.md",
            "manual/input.md",
            "generated/settings.md",
            "generated/parameters.md",
            "manual/spatial.md",
            "manual/output.md",
        ],
        "The model" => [
            "model/overview.md",
            "model/market.md",
            "model/resources.md",
            "model/management.md",
            "model/carbon.md",
            "model/publications.md",
        ],
        "Reference manual" => [
            "reference/public.md",
            "reference/run.md",
            "reference/core.md",
            "reference/market.md",
            "reference/carbon.md",
            "reference/modeldata.md",
            "reference/spatial.md",
            "reference/output.md",
            "reference/utils.md",
            "reference/cpp.md",
            "reference/index.md",
        ],
        "Development" => [
            "development/contributing.md",
            "Test suite" => "development/tests.md",
            "Status of the port from C++" => "development/port_status.md",
            "Feasibility study of the port" => "development/feasibility.md",
        ],
    ],
    checkdocs = :all,              # every docstring must be in the manual
)

deploydocs(repo = "github.com/forestmod/FFSM.jl.git", devbranch = "main")
