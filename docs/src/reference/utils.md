```@meta
CurrentModule = FFSM
```

# Utilities

Messages, conversions and small helpers (`src/utils.jl`). Several of them keep the behaviour of their C++ equivalents.

```@autodocs
Modules = [FFSM]
Pages = ["utils.jl"]
```

## Constants

| Constants | Meaning |
|:---|:---|
| `MSG_NO_MSG`, `MSG_DEBUG`, `MSG_INFO`, `MSG_WARNING`, `MSG_ERROR`, `MSG_CRITICAL_ERROR` | levels of the messages ([`msgOut`](@ref)) |
| `TYPE_INT`, `TYPE_DOUBLE`, `TYPE_STRING`, `TYPE_BOOL` | types of the settings |
| `DATA_NOW` | current year, in the data requests |
| `WORLD` | world level, in the settings |
| `FT_ALL`, `DIAM_*`, `PROD_*` | groups of forest types, diameter classes and products: see [Names used in the data requests](@ref) |
| `OUTVL_*` | output levels: see [Output data](@ref) |
| `STOCK_INV`, `STOCK_EXTRA`, `STOCK_PRODUCTS`, `EM_ENSUB`, `EM_MATSUB`, `EM_FOROP` | items of the carbon balance |
| `RETNA` | return the no-data value ([`getSTData`](@ref)) |

The constants `DATA_INIT`, `OP_*`, `DOM_*`, `CONSTR_*` and `VAR_*` come from the C++ version and aren't used.
