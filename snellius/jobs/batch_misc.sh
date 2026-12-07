#!/bin/bash
#SBATCH -J misc
#SBATCH -t 0:30:00
#SBATCH -p rome
#SBATCH -c 16
#SBATCH --mem=50G
#SBATCH --constraint=scratch-node

# The two smaller experiments from the README ("Other Experiments").

# We require Python >=3.10 installed:
module load 2025
module load Python/3.13.5-GCCcore-14.3.0
source umbra-loop-artifact/venv/bin/activate

set -x
export PARALLEL=16
REPO=$PWD/umbra-loop-artifact
WORK=$(mktemp -d -p ${TMPDIR:-/tmp})
trap 'rm -rf "$WORK"' EXIT

# Extract Umbra and get wrapper scripts at $WORK/umbra/wrappers/umbra-sql
(cd $REPO && python3 -m util.image snellius/umbra.tar.gz $WORK/umbra umbra-sql)
UMBRA_SQL=$WORK/umbra/wrappers/umbra-sql

# WITH LOOP SSSP fits in 1GiB of query memory
$REPO/misc/load.py --umbra-sql $UMBRA_SQL $HOME/graphs kgs $WORK/kgs.umbra
DATABASE_QUERYMEMORY=1G $UMBRA_SQL $WORK/kgs.umbra $REPO/misc/sssp-loop.sql

# PageRank compiled from GraphAlg to WITH LOOP. Compare the reported exec
# time to Umbra (external driver) PR on wiki-Talk from batch_umbra_ext.sh.
$REPO/misc/load.py --umbra-sql $UMBRA_SQL $HOME/graphs wiki-Talk $WORK/wiki-Talk.umbra
$UMBRA_SQL $WORK/wiki-Talk.umbra $REPO/misc/pr-graphalg.sql

# WITH RECURSIVE SSSP needs >1TiB. This node does not have that much memory,
# so we expect this query to fail with an out-of-memory error.
# Runs last because it may take down the whole job.
$UMBRA_SQL $WORK/kgs.umbra $REPO/misc/sssp-with-recursive.sql
