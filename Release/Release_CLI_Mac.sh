#!/bin/bash

##  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 #
 #  Use of this source code is governed by a BSD-style license that can
 #  be found in the License.html file in the root of the source tree.
 ##

#-----------------------------------------------------------------------
# Helpers
set -e # fail on any error

#-----------------------------------------------------------------------
# Setup
release_directory="$(realpath -- "$(dirname -- "${BASH_SOURCE[0]}")")"
version="$(<"${release_directory}/../Project/version.txt")"

macosx_version_min="10.9"

artifact="MediaInfo_CLI_${version}_Mac.dmg"

#-----------------------------------------------------------------------
# Clean
rm -f "${release_directory}/../Project/Mac/${artifact}"
rm -fr "${release_directory}/build"

#-----------------------------------------------------------------------
# Build
pushd "${release_directory}/../.."
    # Brotli (bundled in the archive): static, both architectures, so the
    # binary does not depend on a Brotli of the build machine
    cmake -S brotli -B "${release_directory}/build/brotli" -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DBROTLI_BUILD_TOOLS=OFF -DBROTLI_DISABLE_TESTS=ON \
          -DCMAKE_OSX_ARCHITECTURES="x86_64;arm64" -DCMAKE_OSX_DEPLOYMENT_TARGET="${macosx_version_min}" \
          -DCMAKE_INSTALL_PREFIX="${release_directory}/build/output" -DCMAKE_INSTALL_LIBDIR=lib
    cmake --build "${release_directory}/build/brotli" --target install

    PKG_CONFIG_PATH="${release_directory}/build/output/lib/pkgconfig" ./CLI_Compile.sh --enable-arch-x86_64 --enable-arch-arm64 --with-macosx-version-min="${macosx_version_min}" --with-graphviz=runtime --with-libcurl=runtime --with-brotli
    binary="${release_directory}/../Project/GNU/CLI/mediainfo"

    architectures="$(lipo -archs "${binary}")"
    case " ${architectures} " in
        *" x86_64 "*) ;;
        *)
            echo "error: ${binary} has no x86_64 architecture" >&2
            exit 1
            ;;
    esac
    case " ${architectures} " in
        *" arm64 "*) ;;
        *)
            echo "error: ${binary} has no arm64 architecture" >&2
            exit 1
            ;;
    esac
popd

#-----------------------------------------------------------------------
# Package
pushd "${release_directory}/../Project/Mac"
    sh ./Make_MI_dmg.sh CLI "${version}"
popd

mv "${release_directory}/../Project/Mac/${artifact}" "${release_directory}/"
