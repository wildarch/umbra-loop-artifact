#!/bin/bash
#SBATCH -J datalog
#SBATCH -t 0:30:00
#SBATCH -p rome
#SBATCH -c 16
#SBATCH -a 0-3
#SBATCH --mem=50G
#SBATCH --constraint=scratch-node

# Requires the FlowLog programs to be compiled first (prepare_flowlog.sh).

# We require Python >=3.10 installed:
module load 2025
module load Python/3.13.5-GCCcore-14.3.0
source umbra-loop-artifact/venv/bin/activate

GRAPHS=(httpd-cspa galen-galen cvc5-cvc5 batik-batik)
ALGORITHMS=(cspa galen cvc5 batik)
GRAPH=${GRAPHS[$SLURM_ARRAY_TASK_ID]}
ALGORITHM=${ALGORITHMS[$SLURM_ARRAY_TASK_ID]}

mkdir -p umbra-loop-artifact/results/datalog
umbra-loop-artifact/datalog/perf/benchmark.py \
    --graph $GRAPH \
    --algorithms $ALGORITHM \
    --systems flowlog,souffle,umbra \
    --reps 3 \
    --threads 16 \
    --csv-dir umbra-loop-artifact/datalog/csv \
    --umbra-tar umbra-loop-artifact/snellius/umbra.tar.gz \
    --souffle-tar umbra-loop-artifact/snellius/souffle.tar.gz \
    --memory 40G \
    --query-memory 30G \
    --output umbra-loop-artifact/results/datalog/$GRAPH.csv
