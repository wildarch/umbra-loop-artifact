#!/bin/bash
# Copy everything needed to run the experiments to the cluster.
# All files keep the repository layout (-R) under umbra-loop-artifact/, so
# that default paths in the scripts work on the cluster as well.
# Run from the repository root.
rsync -rzhPR \
    graphalytics/ag/graphalytics-1.10.0-avantgraph-0.1.0-SNAPSHOT-bin.tar.gz \
    graphalytics/duckdb/graphalytics-1.10.0-duckdb-0.0.1-SNAPSHOT-bin.tar.gz \
    graphalytics/umbra/graphalytics-1.10.0-umbra-0.0.1-SNAPSHOT-bin.tar.gz \
    graphalytics.py \
    util/__init__.py \
    util/image.py \
    datalog/perf/benchmark.py \
    datalog/perf/prepare_flowlog.py \
    datalog/perf/cspa.dl datalog/perf/galen.dl datalog/perf/cvc5.dl datalog/perf/batik.dl \
    datalog/perf/cspa.sql datalog/perf/galen.sql datalog/perf/cvc5.sql datalog/perf/batik.sql \
    datalog/csv/*.tar.gz \
    misc/load.py \
    misc/sssp-loop.sql \
    misc/sssp-with-recursive.sql \
    misc/pr-graphalg.sql \
    snellius/benchmark.properties \
    snellius/create_venv.sh \
    snellius/clean_reports.py \
    snellius/avantgraph.tar.gz \
    snellius/umbra.tar.gz \
    snellius/flowlog.tar.gz \
    snellius/souffle.tar.gz \
    snellius/jobs \
    snellius:umbra-loop-artifact/
