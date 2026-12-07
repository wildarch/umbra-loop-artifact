#!/bin/bash
#SBATCH -J umbra-hang
#SBATCH -t 1:30:00
#SBATCH -p rome
#SBATCH -c 16
#SBATCH --mem=50G
#SBATCH --constraint=scratch-node

# Checks how often Umbra hangs on BFS over kgs (external driver).
# Runs 30 independent repetitions, each with a freshly started server, and
# writes a per-run result plus a summary to $OUT/summary.txt.
#
# A hung query keeps the server busy after Graphalytics' own timeout kills
# the client, and Graphalytics then blocks forever when unloading the graph.
# Each run therefore gets a short Graphalytics timeout (60 s; BFS on kgs
# normally takes ~2 s) and an outer timeout that kills the whole run.

# We require Python >=3.10 installed:
module load 2025
module load Python/3.13.5-GCCcore-14.3.0
source umbra-loop-artifact/venv/bin/activate

REPS=30
OUT=umbra-loop-artifact/results/test-reports/umbra-hang
mkdir -p $OUT

# Benchmark template with a 60 s timeout per run
BENCHMARK=$TMPDIR/benchmark-60.properties
sed 's/^benchmark.custom.timeout = .*/benchmark.custom.timeout = 60/' \
    umbra-loop-artifact/snellius/benchmark.properties > $BENCHMARK

hangs=0
errors=0
for i in $(seq 1 $REPS); do
    before=$(ls -d $TMPDIR/tmp* 2>/dev/null)
    timeout -k 10 150 umbra-loop-artifact/graphalytics.py \
        --system umbra \
        --graphs kgs \
        --algorithms BFS \
        --benchmark $BENCHMARK \
        --reports $OUT/run-$i \
        --reps 1 \
        --threads 16 \
        --umbra-strategy external-driver \
        --umbra-tar umbra-loop-artifact/snellius/umbra.tar.gz \
        --memory 40G \
        --query-memory 30G \
        umbra-loop-artifact/graphalytics/umbra/graphalytics-1.10.0-umbra-0.0.1-SNAPSHOT-bin.tar.gz \
        > $OUT/run-$i.log 2>&1
    rc=$?

    result=$(grep -oE "Benchmark r[0-9]+ has (succeeded|failed[^,]*)" $OUT/run-$i.log | tail -1)
    if [ $rc -eq 124 ] || [ $rc -eq 137 ]; then
        # Outer timeout: kill leftover processes and remove the run's tmpdir
        pkill -9 -f "$TMPDIR/tmp[a-z0-9_]*/(umbra/|graphalytics-)" || true
        for d in $(ls -d $TMPDIR/tmp* 2>/dev/null); do
            echo "$before" | grep -qxF "$d" || rm -rf "$d"
        done
        result="${result:-no result} (outer timeout)"
    fi
    case "$result" in
        *succeeded*) status=ok ;;
        *TIM*|*"outer timeout"*) status=HANG; hangs=$((hangs + 1)) ;;
        *) status=ERROR; errors=$((errors + 1)) ;;
    esac
    echo "run $i $(date +%T): $status ${result:-no result}" | tee -a $OUT/summary.txt
done

echo "hung: $hangs/$REPS, other failures: $errors/$REPS" | tee -a $OUT/summary.txt
