# syntax=docker/dockerfile:1

FROM amazonlinux:2023 AS build

RUN dnf install -y gcc gcc-c++ gmp-devel make ncurses-devel tar xz zip zlib-devel \
  && dnf clean all

RUN curl -fsSLo /tmp/ghc.tar.xz https://downloads.haskell.org/~ghc/9.14.1/ghc-9.14.1-x86_64-rocky8-linux.tar.xz \
  && echo 'f796b25efc1c02f15ab716d69c655b38faab8b398a8d408ba5ff97f41ff2831a  /tmp/ghc.tar.xz' | sha256sum -c - \
  && mkdir /tmp/ghc \
  && tar -xJf /tmp/ghc.tar.xz --strip-components=1 -C /tmp/ghc \
  && cd /tmp/ghc \
  && ./configure --prefix=/opt/ghc \
  && make install \
  && rm -rf /tmp/ghc /tmp/ghc.tar.xz

RUN curl -fsSLo /tmp/cabal.tar.xz https://downloads.haskell.org/~cabal/cabal-install-3.16.1.0/cabal-install-3.16.1.0-x86_64-linux-rocky8.tar.xz \
  && echo '9d3c8be81bfd4c9ddc394ff6995369d5babb8ce431bb8eddda806011a903af69  /tmp/cabal.tar.xz' | sha256sum -c - \
  && tar -xJf /tmp/cabal.tar.xz -C /usr/local/bin cabal \
  && rm /tmp/cabal.tar.xz \
  && cabal update

ENV PATH=/opt/ghc/bin:$PATH
WORKDIR /build
COPY yasumi.cabal ./
COPY app ./app
COPY exe ./exe
COPY test ./test
COPY data ./data

RUN cabal build all --enable-tests --enable-optimization=2 \
  && cabal test calendar-tests --enable-optimization=2 \
  && install -Dm755 "$(cabal list-bin exe:yasumi --enable-tests --enable-optimization=2)" /package/bootstrap \
  && strip /package/bootstrap \
  && install -Dm644 data/calendar.json /package/data/calendar.json \
  && install -Dm644 /usr/lib64/libgmp.so.10 /package/lib/libgmp.so.10 \
  && install -Dm644 /usr/lib64/libz.so.1 /package/lib/libz.so.1 \
  && cd /package \
  && zip -9 /lambda.zip bootstrap data/calendar.json lib/libgmp.so.10 lib/libz.so.1

FROM amazonlinux:2023 AS verify
WORKDIR /var/task
COPY --from=build /package/ ./
RUN LANG=C.UTF-8 LD_LIBRARY_PATH=/var/task/lib DRY_RUN=1 ./bootstrap
COPY --from=build /lambda.zip /

FROM scratch AS artifact
COPY --from=verify /lambda.zip /
