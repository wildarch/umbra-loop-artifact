#!/bin/bash
#SBATCH -J ag
#SBATCH -t 0:30:00
#SBATCH -p rome
#SBATCH -c 16
#SBATCH --mem=50G
#SBATCH --constraint=scratch-node

# We require Python >=3.10 installed:
module load 2025
module load Python/3.13.5-GCCcore-14.3.0
source umbra-loop-artifact/venv/bin/activate

umbra-loop-artifact/graphalytics.py \
    --system avantgraph \
    --graphs kgs \
    --algorithms BFS,CDLP,PR,SSSP,WCC \
    --reports umbra-loop-artifact/results/test-reports/ag \
    --reps 1 \
    --threads 16 \
    --avantgraph-tar umbra-loop-artifact/snellius/avantgraph.tar.gz \
    umbra-loop-artifact/graphalytics/ag/graphalytics-1.10.0-avantgraph-0.1.0-SNAPSHOT-bin.tar.gz
