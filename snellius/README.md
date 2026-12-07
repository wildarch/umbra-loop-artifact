# Snellius Setup
How to run the experiments on a slurm cluster (Snellius), without container runtimes.

Systems are packaged as docker image tarballs that are built locally, copied to the cluster and extracted on the compute node.
Their binaries run through the image's own dynamic linker and libraries (see `util/image.py`), so they do not depend on the cluster's glibc.

## Building (locally)
The Umbra docker image `umbra-docker-e72a14d6d9.tar.gz` is not publicly available.
It can be obtained by contacting Altan Birler (altan.birler@tum.de); place it in the repository root before running `snellius/build_umbra.sh`.

Requires `docker`, `maven` and `java`. Run from the repository root:

```bash
# Graphalytics platform drivers (*-bin.tar.gz)
(cd graphalytics/ag && mvn package -DskipTests -Dmaven.buildNumber.doCheck=false)
(cd graphalytics/duckdb && mvn package -DskipTests)
(cd graphalytics/umbra && mvn package -DskipTests)

# System images (snellius/*.tar.gz)
snellius/build_umbra.sh       # localhost/umbra-release:e72a14d6d9 (from umbra-docker-e72a14d6d9.tar.gz)
snellius/build_avantgraph.sh  # ghcr.io/avantlab/avantgraph:2026-08
snellius/build_flowlog.sh     # FlowLog compiler v0.4.4
snellius/build_souffle.sh     # Souffle a1303be, with the datalog/perf programs precompiled

snellius/sync.sh
```

## Initial setup (on the login node)
```bash
cd umbra-loop-artifact

# We require Python >=3.10 installed:
module load 2025
module load Python/3.13.5-GCCcore-14.3.0

./snellius/create_venv.sh
```

Datasets are expected at:
- `$HOME/graphs`: LDBC Graphalytics graphs (see `graphalytics/download_datasets.sh`)
- `umbra-loop-artifact/datalog/csv`: Datalog inputs converted with `datalog/convert_datasets.py` (`<graph>.tar.gz`), copied by `snellius/sync.sh`

FlowLog programs are compiled on the cluster, which requires Rust (`cargo` on `$PATH`, e.g. via rustup):

```bash
sbatch umbra-loop-artifact/snellius/jobs/prepare_flowlog.sh
```

Souffle programs are already compiled inside `souffle.tar.gz`.

## Running
Submit jobs from `$HOME`. Each job script loads the Python module and activates the venv.

| Job | Experiment |
|-----|------------|
| `jobs/batch_avantgraph.sh` | Graphalytics, AvantGraph |
| `jobs/batch_duckdb.sh` | Graphalytics, DuckDB |
| `jobs/batch_umbra_ext.sh` | Graphalytics, Umbra (external driver) |
| `jobs/batch_umbra_loop.sh` | Graphalytics, Umbra (`WITH LOOP`) |
| `jobs/batch_umbra_uk.sh` | Graphalytics, Umbra (`USING KEY`) |
| `jobs/batch_datalog.sh` | Datalog: FlowLog, Souffle and Umbra (after `prepare_flowlog.sh`) |
| `jobs/batch_misc.sh` | Other experiments (`misc/`) |

The Graphalytics jobs are array jobs with one task per graph.
`jobs/debug_*.sh` run a single system on `kgs` with one repetition, useful as a smoke test before submitting the full array.
`jobs/debug_datalog.sh` likewise runs only the `galen` program with one repetition.
`jobs/debug_umbra_hang.sh` runs Umbra BFS on `kgs` (external driver) 30 times, each with a fresh server and a 60 s timeout, and counts how many runs hang (summary in `umbra-loop-artifact/results/test-reports/umbra-hang/summary.txt`).

## Collecting results
Graphalytics reports are written to `umbra-loop-artifact/results/reports/<job>/<task>/` (debug jobs: `umbra-loop-artifact/results/test-reports/<job>/`), Datalog results to `umbra-loop-artifact/results/datalog/<graph>.csv`.
Strip the reports down to `results.json` and `benchmark-full.log` before copying them back:

```bash
umbra-loop-artifact/snellius/clean_reports.py umbra-loop-artifact/results/reports umbra-loop-artifact/results/reports-clean
```

To combine the Datalog results, concatenate the CSVs (keeping one header).
