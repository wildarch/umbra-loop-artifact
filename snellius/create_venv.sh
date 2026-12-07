#!/bin/bash
rm -rf ./venv
python3 -m venv ./venv
./venv/bin/pip install duckdb==1.5.0 "psycopg[binary]" jproperties psutil
