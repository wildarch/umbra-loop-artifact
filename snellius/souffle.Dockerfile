# Souffle, plus the Datalog programs from datalog/perf compiled to binaries.
# Build context is datalog/perf (see build_souffle.sh).
FROM ubuntu:24.04 AS build

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    bison build-essential ca-certificates clang cmake flex g++ git libffi-dev \
    libncurses-dev libsqlite3-dev make mcpp python3 sqlite3 zlib1g-dev

RUN git clone https://github.com/souffle-lang/souffle.git /souffle \
    && cd /souffle \
    && git checkout a1303be3c0166400dee3d1f36f0d96abe03e6901 \
    && cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DSOUFFLE_DOMAIN_64BIT=ON -DSOUFFLE_ENABLE_TESTING=OFF \
    && cmake --build build -j"$(nproc)"

COPY *.dl prepare_souffle.py /datalog/
RUN python3 /datalog/prepare_souffle.py \
    --algorithms cspa,galen,cvc5,batik \
    --algorithms-dir /datalog \
    --compiler /souffle/build/src/souffle \
    --output-dir /opt/souffle-compiled

FROM ubuntu:24.04

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    libffi8 libgomp1 libncurses6 libsqlite3-0 zlib1g \
    && apt-get clean && rm -rf /var/lib/apt/lists/*
COPY --from=build /opt/souffle-compiled /opt/souffle-compiled
# Fail the build if a runtime library is missing.
RUN for b in /opt/souffle-compiled/*; do ! ldd "$b" | grep 'not found'; done
