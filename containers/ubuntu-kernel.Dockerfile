FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
RUN sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/ubuntu.sources \
 && apt-get update \
 && apt-get build-dep -y linux \
 && apt-get install -y --no-install-recommends \
      gcc-aarch64-linux-gnu ccache fakeroot \
 && rm -rf /var/lib/apt/lists/*
