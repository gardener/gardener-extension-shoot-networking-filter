# SPDX-FileCopyrightText: Contributors to the Gardener project
#
# SPDX-License-Identifier: Apache-2.0

############# builder
FROM --platform=$BUILDPLATFORM golang:1.27.5@sha256:136941523eae697a27517a6ecc060bdb3638096779dc6159a0760eb4f784a0cd AS builder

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
FROM  gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5 AS gardener-extension-shoot-networking-filter
WORKDIR /

COPY charts /charts
COPY --from=builder /out/gardener-extension-shoot-networking-filter /gardener-extension-shoot-networking-filter
ENTRYPOINT ["/gardener-extension-shoot-networking-filter"]

FROM  gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5 AS gardener-extension-shoot-networking-filter-admission
WORKDIR /

COPY --from=builder /out/gardener-extension-shoot-networking-filter-admission /gardener-extension-shoot-networking-filter-admission
ENTRYPOINT ["/gardener-extension-shoot-networking-filter-admission"]