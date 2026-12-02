#!/bin/bash

#---------------------------------------
#  Shell script to run a single ffsm scenario with the Julia port of FFSM++, where the scenario name is
#  the last argument and the input file is the first (optional) argument.
# e.g. ./run_single_scenario.sh 'data/ffsmInput_2015_wdulef.ods' 'baseline'
#      ./run_single_scenario.sh 'baseline'
#
#  As with the C++ version, the script is run from the project directory (where this script can be
#  symlinked): the input file path, its data and output folders and logs/<scenario>.txt (stdout and
#  stderr) are relative to it.
#  The FFSM package (Project.toml, ffsm.jl, src/) is found from the real location of this script, following
#  symlinks: it must be in a clone of the FFSM.jl repository (instantiated once with
#  julia --project=<clone> -e 'using Pkg; Pkg.instantiate()').
#  Set the JULIA environment variable to use a julia executable other than the one in the PATH.
#---------------------------------------

JULIA=${JULIA:-julia}
MODEL_ROOT="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
mkdir -p logs

if [ $# -eq 2 ]
  then
    "$JULIA" --project="$MODEL_ROOT" "$MODEL_ROOT/ffsm.jl" -s "$2" -i "$1" > "logs/${2}.txt" 2>&1
    status=$?
    scenario=$2
    msg="on input file $1"
  else
   if [ $# -eq 1 ]
    then
     "$JULIA" --project="$MODEL_ROOT" "$MODEL_ROOT/ffsm.jl" -s "$1" > "logs/${1}.txt" 2>&1
     status=$?
     scenario=$1
     msg=""
    else
     echo "ERROR: this script must be called with either 1 argument (scenario name) or 2 arguments (input file, scenario name)"
     exit 1
   fi
fi

if [ $status -eq 0 ]
  then
    echo "Ended running scenario" $scenario $msg
  else
    echo "ERROR: scenario" $scenario $msg "failed (exit code $status), see logs/${scenario}.txt"
fi
exit $status
