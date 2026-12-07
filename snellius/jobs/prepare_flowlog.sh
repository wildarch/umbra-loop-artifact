#!/bin/bash
#SBATCH -J flowlog-compile
#SBATCH -t 0:30:00
#SBATCH -p rome
#SBATCH -c 16
#SBATCH --mem=28G
#SBATCH --constraint=scratch-node

# Compiles the FlowLog programs to umbra-loop-artifact/datalog/perf/compiled/.
# Requires cargo on $PATH.

# We require Python >=3.10 installed:
module load 2025
module load Python/3.13.5-GCCcore-14.3.0
source umbra-loop-artifact/venv/bin/activate

umbra-loop-artifact/datalog/perf/prepare_flowlog.py \
    --algorithms cspa,galen,cvc5,batik \
    --flowlog-tar umbra-loop-artifact/snellius/flowlog.tar.gz
