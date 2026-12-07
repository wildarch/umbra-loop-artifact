FROM debian:trixie-slim

ADD https://github.com/flowlog-rs/flowlog/releases/download/flowlog-compiler-v0.4.4/flowlog-compiler-0.4.4-x86_64-unknown-linux-gnu.tar.gz /flowlog.tar.gz
RUN tar xvf /flowlog.tar.gz \
    && mv /flowlog-compiler-0.4.4-x86_64-unknown-linux-gnu/flowlog-compiler /usr/local/bin/ \
    && rm -r /flowlog.tar.gz /flowlog-compiler-0.4.4-x86_64-unknown-linux-gnu
