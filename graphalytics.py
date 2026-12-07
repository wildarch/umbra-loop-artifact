#!/usr/bin/env python3
"""Run the LDBC Graphalytics benchmark for one system.

Extracts a Graphalytics platform tarball into a temporary directory,
configures it from the snellius/benchmark.properties template, sets up the
system under test and copies the resulting reports to --reports.

Works locally as well as on a slurm cluster: systems are run from docker image
tarballs (see snellius/build_*.sh) without a container runtime.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from string import Template

from util.image import (ROOT, SNELLIUS, extract_tar, pick_port, setup_image,
                        shutdown_server, wait_for_port)

UMBRA_STRATEGIES = ['external-driver', 'loop', 'using-key']


def run_benchmark(graphalytics_dir):
    subprocess.run(['bin/sh/run-benchmark.sh'], cwd=graphalytics_dir)


def run_duckdb(graphalytics_dir):
    run_benchmark(graphalytics_dir)


def run_avantgraph(tmpdir, graphalytics_dir, avantgraph_tar):
    binaries = ['ag-schema', 'ag-load-graph', 'ag-csr', 'avantgraph']
    wrappers = setup_image(avantgraph_tar, tmpdir / 'avantgraph', binaries)

    # Point the platform configuration at the wrapper scripts
    with open(graphalytics_dir / 'config/platform.properties', 'a') as f:
        f.write('\n')
        for binary, wrapper in wrappers.items():
            f.write(f'platform.avantgraph.{binary} = {wrapper}\n')

    run_benchmark(graphalytics_dir)


def run_umbra(tmpdir, graphalytics_dir, server_port, umbra_tar, memory=None,
              query_memory=None, parallel=None):
    umbra = setup_image(umbra_tar, tmpdir / 'umbra',
                        ['umbra-sql', 'umbra-server'])

    # Create the database and let the benchmark log in as postgres/postgres
    db_path = tmpdir / 'umbra.db'
    subprocess.run([
        umbra['umbra-sql'], '-createdb', db_path,
        graphalytics_dir / 'bin/sql/init.sql',
    ], check=True)

    server_env = {}
    if memory:
        server_env['MEMORY'] = memory
    if query_memory:
        server_env['DATABASE_QUERYMEMORYSIZE'] = query_memory
    if parallel:
        server_env['PARALLEL'] = str(parallel)
    server = subprocess.Popen([
        umbra['umbra-server'], db_path,
        '-address=localhost', f'-port={server_port}',
    ], env=server_env)

    try:
        wait_for_port(server_port)
        run_benchmark(graphalytics_dir)
    finally:
        print('stopping server')
        shutdown_server(server)


def platform_config(args, server_port):
    """Benchmark properties specific to the system under test.

    Only the system under test gets settings, so that e.g.
    platform.umbra.iteration-strategy in the reports tells Umbra runs apart.
    """
    if args.system == 'umbra':
        return '\n'.join([
            f'platform.umbra.server-port = {server_port}',
            f'platform.umbra.iteration-strategy = {args.umbra_strategy}',
        ])
    return ''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    # Paths to key resources
    parser.add_argument('graphalytics_tar', type=Path,
                        help='graphalytics platform *-bin.tar.gz')
    parser.add_argument('--tmpdir', type=Path,
                        default=os.getenv('TMPDIR') or '/tmp')
    parser.add_argument('--benchmark', type=Path,
                        default=SNELLIUS / 'benchmark.properties',
                        help='benchmark.properties template')
    parser.add_argument('--graphs-dir', type=Path,
                        default=Path.home() / 'graphs')
    parser.add_argument('--reports', type=Path, default=ROOT / 'reports')
    parser.add_argument('--system', required=True,
                        choices=['avantgraph', 'duckdb', 'umbra'])
    parser.add_argument('--avantgraph-tar', type=Path,
                        default=SNELLIUS / 'avantgraph.tar.gz')
    parser.add_argument('--umbra-tar', type=Path,
                        default=SNELLIUS / 'umbra.tar.gz')
    # Configure the benchmark
    parser.add_argument('--graphs', default='example-directed')
    parser.add_argument('--task-id', type=int,
                        help='only run the graph at this index of --graphs '
                             '(e.g. $SLURM_ARRAY_TASK_ID)')
    parser.add_argument('--algorithms', default='BFS,CDLP,PR,SSSP,WCC')
    parser.add_argument('--reps', type=int, default=1)
    parser.add_argument('--umbra-strategy', choices=UMBRA_STRATEGIES,
                        default='external-driver')
    parser.add_argument('--memory', help='Umbra server memory limit')
    parser.add_argument('--query-memory',
                        help='Umbra query memory limit, sets '
                             'DATABASE_QUERYMEMORYSIZE (e.g. 20G)')
    parser.add_argument('--threads', type=int, default=16)
    args = parser.parse_args()

    benchmark_tmpl = Template(args.benchmark.read_text())

    with tempfile.TemporaryDirectory(dir=args.tmpdir) as tmpdir:
        tmpdir = Path(tmpdir)
        # Point everything started from here (Graphalytics JVMs, systems under
        # test) at a directory that is removed when the benchmark ends, so
        # leftovers such as extracted libduckdb_java*.so files do not pile up.
        run_tmp = tmpdir / 'tmp'
        run_tmp.mkdir()
        os.environ['TMPDIR'] = str(run_tmp)
        print(f"extract {args.graphalytics_tar} to {tmpdir}")
        extract_tar(args.graphalytics_tar, tmpdir)

        # Get the name of the folder inside the extracted tar
        graphalytics_dir = tmpdir / args.graphalytics_tar.name.removesuffix(
            '-bin.tar.gz')

        print('configuring benchmark')
        shutil.copytree(graphalytics_dir / 'config-template',
                        graphalytics_dir / 'config')

        server_port = pick_port()

        graphs = args.graphs.split(',')
        if args.task_id is not None:
            graphs = [graphs[args.task_id]]
        (graphalytics_dir / 'config/benchmark.properties').write_text(
            benchmark_tmpl.substitute(
                graphs=','.join(graphs),
                algorithms=args.algorithms,
                repetitions=args.reps,
                graphs_dir=args.graphs_dir.resolve(),
                portexec=pick_port(),
                portrun=pick_port(),
                platform_config=platform_config(args, server_port)))

        print('running benchmark')
        if args.system == 'duckdb':
            run_duckdb(graphalytics_dir)
        elif args.system == 'avantgraph':
            run_avantgraph(tmpdir, graphalytics_dir, args.avantgraph_tar)
        elif args.system == 'umbra':
            run_umbra(tmpdir, graphalytics_dir, server_port, args.umbra_tar,
                      args.memory, args.query_memory, args.threads)
        else:
            print(f"Unsupported system: {args.system}")
            sys.exit(1)

        print(f'copying reports to {args.reports}')
        shutil.copytree(graphalytics_dir / 'report', args.reports,
                        dirs_exist_ok=True)


if __name__ == '__main__':
    main()
