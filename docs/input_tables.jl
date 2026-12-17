# Pages of the settings and of the forest and product parameters, generated from the reference input file
# (test/data/ffsmInput.ods): the descriptions are those of its `settings` and `meta` sheets. What these sheets don't
# tell (variables computed by the model, some units) is completed here.

using EzXML, ZipArchives

const REFERENCE_INPUT = joinpath(pkgdir(FFSM), "test", "data", "ffsmInput.ods")
const SOURCE_CODE = join(read(f, String) for f in readdir(joinpath(pkgdir(FFSM), "src"); join = true))

"Rows of a sheet: for each cell the list of its paragraphs (the reader of the model keeps only the first one)"
function sheetRows(sheet)
    doc = parsexml(zip_readentry(ZipReader(read(REFERENCE_INPUT)), "content.xml", String))
    table = only(filter(t -> FFSM._attr(t, "name") == sheet, findall("//*[local-name()='table']", root(doc))))
    rows = Vector{Vector{String}}[]
    for r in FFSM._childElements(table, "table-row")
        cells = Vector{String}[]
        for c in FFSM._childElements(r, "table-cell")
            ps = [strip(nodecontent(p)) for p in FFSM._childElements(c, "p")]
            append!(cells, fill(String.(filter(!isempty, ps)), min(FFSM._repeated(c), 200)))
        end
        push!(rows, cells)
    end
    return rows
end

esc(s) = replace(s, r"([\\`*_\[\]$#|])" => s"\\\1")
code(s) = string('`', s, '`')

# ---- settings ----

# what the notes of the sheet don't say, or say for the C++ version
const SETTING_NOTES = Dict(
    "outDetailedHv" => "The output is in the file `detailedHV_<scenario>.csv`.",
    "usePixelData" => "Only `true` is possible: the non-spatial version of the model hasn't been ported to Julia.",
    "linearSolver" => "To use `ma27` or `ma57`, give the path of the HSL library (see [HSL linear solvers](@ref)).",
    "initialRandomShuffle" => "It is applied to all the layers read from a file, also to the non-integer ones.",
    "mr" => "It can also be given by region, or as `mr` in the forest data.",
    "randomSeed" => "Without this setting the seed is 123.",
    "debugVariablesToPrint" => "The pixel values are printed only with `outputLevel` 25.",
)

function settingsPage(io)
    println(io, """
        # Settings

        The settings of the `settings` sheet of the input file, with the values of the reference file. A scenario can change
        them in its own settings table (see [Input data](@ref)). The settings with a single value are constant; with more
        values, `value_0` is the one of the initial year, `value_1` of the following one, and so on, for the settings that
        the model reads every year, while for the others they are a list (e.g. the products).

        !!! note
            This page is generated from the reference input file when the documentation is built.
        """)
    title = ""
    names = String[]
    for row in sheetRows("settings")
        isempty(row) && continue
        name = join(row[1])
        if startswith(name, "#")
            t = strip(name, ['#', ' ', '.'])
            # the titles of the sections; the other comments are notes on single settings
            occursin(r"^(Files and|Debugging|Output set|Other set|Forest dyn|Market|Carbon mod|Management|Pathogen|Experimental)", t) &&
                (title = replace(t, r" \(.*" => "", r" /.*" => "", "Module" => "module"))
            continue
        end
        (name == "" || name == "name") && continue
        if title != ""
            println(io, "\n## ", title, endswith(title, "module") ? " settings" : "", "\n")
            title = ""
        end
        push!(names, name)
        values = [v for v in (join(c, " ") for c in row[5:end]) if v != ""]
        length(values) > 20 && (values = vcat(values[1:20], "..."))
        region = join(row[3])
        println(io, "- **", code(name), "** (", join(row[2]), region == "" ? "" : ", region $region", "): ", join(code.(values), ", "), "\n")
        # the possible values ("10 → ...", "true: ...") as a list
        isOption(p) = occursin(r"^\S+ → |^(true|false): "i, p)
        for (i, p) in enumerate(row[4])
            startswith(p, "\\cite") && continue
            println(io, isOption(p) ? "  - " : "  ", esc(p))
            (isOption(p) && i < length(row[4]) && isOption(row[4][i+1])) || println(io)
        end
        haskey(SETTING_NOTES, name) && println(io, "  ", SETTING_NOTES[name], "\n")
        occursin("\"$name\"", SOURCE_CODE) || println(io, "  *Not used by the Julia version.*\n")
    end
    missingNotes = setdiff(keys(SETTING_NOTES), names)
    isempty(missingNotes) || error("notes on settings that are not in the input file: $missingNotes")
end

# ---- forest and product data ----

const VOL = "Mm^3"
const PRICE = "€/m^3"
# units missing in the `meta` sheet; those of FIXED replace the ones of the sheet, different from what the code does
const UNITS = Dict(("forData", v) => u for (u, vs) in (
        VOL => ["hV", "vMort"], "ha" => ["forArea", "harvestedArea", "regArea"], "€/ha/year" => ["expReturns"], "€/year" => ["sumExpReturns"],
        "M€" => ["polBal_fiSub"], "dimensionless" => ["hr", "finalHarvestFlag", "betaCoef", "betaCoef_multiplier"], "t CO2/ha" => ["carbonRef"]) for v in vs)
merge!(UNITS, Dict(("prodData", v) => u for (u, vs) in (
        VOL => ["da", "dc", "dl", "dt", "in", "rt", "sa", "sc", "sl", "st", "st_fromFor", "st_fromHarv", "st_or"],
        PRICE => ["pl", "pc", "pw", "ct", "m"], "M€" => ["surplus_cons", "surplus_prod", "polBal_mktDirInt_d", "polBal_mktDirInt_s", "polBal_tcSub", "polBal_trSub"],
        "dimensionless" => ["eol2e_share", "psi", "sigma", "q1", "t1", "supply_fromForestShare", "pol_mktDirInt_d", "pol_mktDirInt_s",
                            "pol_mktStr_d", "pol_mktStr_s", "pol_tcSub", "pol_trSub"],
        "m^3/m^3" => ["a", "a_pr"]) for v in vs))
const FIXED = Dict(("forData", "hProductivity") => "m^3/ha/year")

# variables that are not in the `meta` sheet: (table, name, description, unit, input, notes)
const OTHER_VARIABLES = [
    ("forData", "mr", "Management rate", "dimensionless", true, "Optional: it replaces the setting with the same name"),
    ("forData", "vMortAdd", "Yearly death volumes from the additional mortality", VOL, false, ""),
    ("forData", "usableDeadTimber", "Dead timber usable for the primary products", VOL, false, "By region"),
    ("forData", "totalShareInvadedArea", "Share of the forest area with pathogens", "dimensionless", false, "By region, only with the pathogen module"),
    ("forData", "hProductivityByDc", "Harvested volumes per harvested area and year of age, by diameter class", "m^3/ha/year", false, ""),
    ("prodData", "expcost", "Exploitation costs of the primary products", PRICE, true, "Optional, default 0. An empty product means all the products. See the market module"),
    ("prodData", "expcost_comp", "Exploitation costs by unit of composite supply", "€ by composite unit", false, "Computed from expcost"),
    ("prodData", "gamma_d_incr", "Supply elasticity over increasing usable dead timber", "dimensionless", true, ""),
    ("prodData", "gamma_d_decr", "Supply elasticity over decreasing usable dead timber", "dimensionless", true, ""),
    ("prodData", "in_deathTimber", "Usable dead timber (for a given primary product)", VOL, false, ""),
    ("prodData", "k", "Production capacity", VOL, false, ""),
    ("prodData", "ff, bb", "Coefficients of the supply function and of its integral", "", false, "Calibrated every year"),
    ("prodData", "gg, aa", "Coefficients of the demand function and of its integral", "", false, "Calibrated every year"),
    ("prodData", "t1_polCorr, q1_polCorr", "t1 and q1 corrected by the market structure policies", "dimensionless", false, ""),
]
# descriptions missing in the `meta` sheet
const DESCRIPTIONS = Dict(
    ("forData", "carbonRef") => "Reference carbon stock for the Hartman payments with exogenous reference",
    ("forData", "finalHarvestFlag") => "Share of the harvest that is a final harvest (the rest are thinnings, which don't free the area)",
)
const NOT_READ = [("prodData", "pickling"), ("prodData", "supply_fromNonForVol")]    # pickling is read from the settings

function parametersPage(io)
    println(io, """
        # Forest and product data

        The parameters of the `forData` and `prodData` sheets of the input file, and the variables that the model computes
        and stores with them. All of them can be read after a run with [`getForData`](@ref FFSM.getForData) and [`getProdData`](@ref FFSM.getProdData), and
        printed in the output files (settings `outForVariables` and `outProdVariables`).

        Volumes are in Mm³, areas in ha, prices in €/m³ and policy balances and surpluses in M€.
        The composite quantities and prices (`sc`, `dc`, `pc`) are index numbers, not physical volumes and prices per m³
        (see [Market module](@ref)).

        !!! note
            This page is generated from the `meta` sheet of the reference input file when the documentation is built.
        """)
    rows = sheetRows("meta")
    header = findfirst(r -> length(r) >= 6 && join(r[1]) == "domain", rows)
    meta = [(String.(join.(r[1:6], " "))...,) for r in rows[header+1:end] if length(r) >= 6 && join(r[1]) in ("forData", "prodData")]
    vars = [(t, n, d == "" ? get(DESCRIPTIONS, (t, n), "") : d, get(FIXED, (t, n), u == "" ? get(UNITS, (t, n), "") : u), i == "TRUE",
             (t, n) in NOT_READ ? "Not read by the model" * (o == "" ? "" : ". " * o) : o) for (t, n, d, u, i, o) in meta]
    for v in OTHER_VARIABLES
        any(x -> x[1] == v[1] && x[2] == v[2], vars) && error("$(v[2]) is now described in the meta sheet: remove it from OTHER_VARIABLES")
        push!(vars, v)
    end
    unit(u) = replace(esc(u), "^3" => "³", "CO2" => "CO₂", "m3" => "m³", "Mm^3" => "Mm³", "M m³" => "Mm³")
    for (t, title) in (("forData", "Forest data"), ("prodData", "Product data")), input in (true, false)
        println(io, "\n## ", title, input ? ": input" : ": computed by the model", "\n")
        println(io, "| Name | Description | Unit | Notes |\n|:---|:---|:---|:---|")
        for v in sort(filter(x -> x[1] == t && x[5] == input, vars); by = x -> lowercase(x[2]))
            println(io, "| ", join(code.(split(v[2], ", ")), ", "), " | ", esc(v[3]), " | ", unit(v[4]), " | ", esc(v[6]), " |")
        end
    end
end

function writeInputTables(dest)
    mkpath(dest)
    open(settingsPage, joinpath(dest, "settings.md"), "w")
    open(parametersPage, joinpath(dest, "parameters.md"), "w")
end
