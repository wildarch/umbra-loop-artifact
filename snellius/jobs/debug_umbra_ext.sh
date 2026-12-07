#!/bin/bash
#SBATCH -J umbra-ext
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
    --system umbra \
    --graphs kgs \
    --algorithms BFS,CDLP,PR,SSSP,WCC \
    --reports umbra-loop-artifact/results/test-reports/umbra-ext \
    --reps 1 \
    --threads 16 \
    --umbra-strategy external-driver \
    --umbra-tar umbra-loop-artifact/snellius/umbra.tar.gz \
    --memory 40G \
    --query-memory 30G \
    umbra-loop-artifact/graphalytics/umbra/graphalytics-1.10.0-umbra-0.0.1-SNAPSHOT-bin.tar.gz
