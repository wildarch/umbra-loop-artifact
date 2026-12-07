#!/bin/bash
#SBATCH -J datalog
#SBATCH -t 0:30:00
#SBATCH -p rome
#SBATCH -c 16
#SBATCH --mem=50G
#SBATCH --constraint=scratch-node

# Requires the FlowLog programs to be compiled first (prepare_flowlog.sh).

# We require Python >=3.10 installed:
module load 2025
module load Python/3.13.5-GCCcore-14.3.0
source umbra-loop-artifact/venv/bin/activate

mkdir -p umbra-loop-artifact/results/test-reports/datalog
umbra-loop-artifact/datalog/perf/benchmark.py \
    --graph galen-galen \
    --algorithms galen \
    --systems flowlog,souffle,umbra \
    --reps 1 \
    --threads 16 \
    --csv-dir umbra-loop-artifact/datalog/csv \
    --umbra-tar umbra-loop-artifact/snellius/umbra.tar.gz \
    --souffle-tar umbra-loop-artifact/snellius/souffle.tar.gz \
    --memory 32G \
    --output umbra-loop-artifact/results/test-reports/datalog/galen-galen.csv
