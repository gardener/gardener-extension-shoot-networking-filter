# SPDX-FileCopyrightText: Contributors to the Gardener project
#
# SPDX-License-Identifier: Apache-2.0

############# builder
FROM --platform=$BUILDPLATFORM golang:1.27.4@sha256:6c84d962396dfb090cedb41e7ec9e9f979888641bb159a317a2bcb11c4f99bd5 AS builder

ARG TARGETARCH

WORKDIR /go/src/github.com/gardener/gardener-extension-shoot-networking-filter

# Copy go mod and sum files
COPY go.mod go.sum ./
# Download all dependencies. Dependencies will be cached if the go.mod and go.sum files are not changed
RUN go mod download

COPY . .

ARG EFFECTIVE_VERSION
# Cross-compile natively on the build platform instead of running the toolchain under emulation.
# 'go install' places cross-compiled binaries in /go/bin/<goos>_<goarch>/ (and directly in /go/bin/ when
# target == host), so collect them in /out to get a stable path for the COPY steps below.
RUN GOOS=linux GOARCH=$TARGETARCH make install EFFECTIVE_VERSION=$EFFECTIVE_VERSION \
 && mkdir /out \
 && find /go/bin -type f -exec cp {} /out/ \;

############# gardener-extension-shoot-networking-filter
FROM  gcr.io/distroless/static-debian13:nonroot@sha256:aafe993665bf6200db38a02c11a9351e782a84b6a45e7f33b6695638c88e3931 AS gardener-extension-shoot-networking-filter
WORKDIR /

COPY charts /charts
COPY --from=builder /out/gardener-extension-shoot-networking-filter /gardener-extension-shoot-networking-filter
ENTRYPOINT ["/gardener-extension-shoot-networking-filter"]

FROM  gcr.io/distroless/static-debian13:nonroot@sha256:aafe993665bf6200db38a02c11a9351e782a84b6a45e7f33b6695638c88e3931 AS gardener-extension-shoot-networking-filter-admission
WORKDIR /

COPY --from=builder /out/gardener-extension-shoot-networking-filter-admission /gardener-extension-shoot-networking-filter-admission
ENTRYPOINT ["/gardener-extension-shoot-networking-filter-admission"]