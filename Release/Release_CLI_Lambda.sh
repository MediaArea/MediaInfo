#!/bin/bash

##  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 #
 #  Use of this source code is governed by a BSD-style license that can
 #  be found in the License.html file in the root of the source tree.
 ##

# This script is intended to run on a Amazon Linux environment with the following prerequisites:
# Development Tools package group and git, zip, cmake, zlib-devel, perl-IPC-Cmd packages, perl-Time-Piece installed

#-----------------------------------------------------------------------
# Helpers
set -e # fail on any error
release_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
version="$(<"${release_directory}/../Project/version.txt")"
arch="$(uname -m)"

openssl_branch="openssl-4.0.3"
curl_branch="curl-8_23_0"

export CXXFLAGS="-fPIC"
export CFLAGS="-fPIC"

export MAKEOPTS="-j$(nproc)"

#-----------------------------------------------------------------------
# Clean
rm -fr "${release_directory}/build"
rm -fr "${release_directory}/output"
rm -fr "${release_directory}/MediaInfo_CLI_${version}_Lambda_${arch}"
rm -fr "${release_directory}/MediaInfo_CLI_${version}_Lambda_${arch//aarch64/arm64}.zip"

mkdir "${release_directory}/build"
mkdir "${release_directory}/output"
mkdir "${release_directory}/MediaInfo_CLI_${version}_Lambda_${arch}"

#-----------------------------------------------------------------------
# Build openssl
pushd "${release_directory}/build"
    git clone --depth=1 https://github.com/openssl/openssl.git -b ${openssl_branch}
    pushd openssl
        # OpenSSL 4.1's AVX-512 Keccak assembly calls globally visible helpers,
        # which produces non-PIC PC-relative relocations in libcrypto.a.
        # perl -0pi -e 's/^(\.globl\s+)(keccak_1600_(?:permute|init_state|load_state_x4|save_state_x4|partial_add_x4|extract_bytes_x4))$/$1$2\n.hidden $2/mg' crypto/sha/asm/keccak1600x4-avx512vl.pl

        # OpenSSL 4.0.3 and 4.1.0 do not close the ARMv9 SVE2 generator's output pipe,
        # so the final labels can be missing when the assembler starts.
        perl -pi -e 's/^ STDOUT or die/close STDOUT or die/' crypto/poly1305/asm/poly1305-armv9-sve2.pl

        ./Configure linux-${arch} no-shared no-docs --prefix="${release_directory}/output" --libdir="${release_directory}/output/lib"
        make install
    popd
popd

#-----------------------------------------------------------------------
# Build curl
pushd "${release_directory}/build"
    git clone --depth=1 https://github.com/curl/curl.git -b ${curl_branch}
    pushd curl
        autoreconf -if
        ./configure --enable-static --disable-shared --with-ssl="${release_directory}/output" --prefix="${release_directory}/output" --libdir="${release_directory}/output/lib"
        make install
    popd
popd

#-----------------------------------------------------------------------
# Build Brotli
pushd "${release_directory}/build"
    git clone --depth=1 https://github.com/MediaArea/brotli.git
    pushd brotli
        cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DBROTLI_BUILD_TOOLS=OFF -DBROTLI_DISABLE_TESTS=ON -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
              -DCMAKE_INSTALL_PREFIX="${release_directory}/output" -DCMAKE_INSTALL_LIBDIR=lib
        cmake --build build --target install
    popd
popd

#-----------------------------------------------------------------------
# Build ZenLib
pushd "${release_directory}/../../ZenLib/Project/GNU/Library"
    autoreconf -if
    ./configure --enable-static --disable-shared
    make
popd

#-----------------------------------------------------------------------
# Build MediaInfoLib
pushd "${release_directory}/../../MediaInfoLib/Project/GNU/Library"
    autoreconf -if
    # Set PKG_CONFIG_PATH to allow libcurl .pc to find the its dependencies, and to find Brotli
    PKG_CONFIG_PATH="${release_directory}/output/lib/pkgconfig" ./configure --enable-static --disable-shared --enable-staticlibs --with-libcurl="${release_directory}/output" --with-brotli
    make
popd

#-----------------------------------------------------------------------
# Build MediaInfo CLI
pushd "${release_directory}/../Project/GNU/CLI"
    autoreconf -if
    ./configure --enable-staticlibs
    make
popd

#-----------------------------------------------------------------------
# Package
pushd "${release_directory}/MediaInfo_CLI_${version}_Lambda_${arch}"
    mkdir bin
    cp "${release_directory}/build/openssl/LICENSE.txt" LICENSE.openssl
    cp "${release_directory}/build/curl/COPYING" LICENSE.curl
    cp "${release_directory}/build/brotli/LICENSE" LICENSE.brotli
    cp "${release_directory}/../LICENSE" .
    cp "${release_directory}/../Project/GNU/CLI/mediainfo" bin/mediainfo
    zip -r -y "../MediaInfo_CLI_${version}_Lambda_${arch//aarch64/arm64}.zip" .
popd
