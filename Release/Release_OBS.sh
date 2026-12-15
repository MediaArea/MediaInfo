#!/bin/bash

##  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 #
 #  Use of this source code is governed by a BSD-style license that can
 #  be found in the License.html file in the root of the source tree.
 ##

# Fill Release/obs/ with the files to upload to the OBS repository
# (debtransform .dsc + RPM spec + PKGBUILD + debian files + source archive).
#
# Usage: Release_OBS.sh
# Run Release_Source.sh first (it creates Release/source/).

set -e # fail on any error

#-----------------------------------------------------------------------
# Setup
release_directory="$(realpath -- "$(dirname -- "${BASH_SOURCE[0]}")")"
version="$(<"${release_directory}/../Project/version.txt")"

#-----------------------------------------------------------------------
# Create obs repository
mkdir "${release_directory}/obs"

cp "${release_directory}/../Project/OBS/mediainfo.spec" "${release_directory}/obs/"
cp "${release_directory}/../Project/OBS/mediainfo.changes" "${release_directory}/obs/"
cp "${release_directory}/../Project/OBS/mediainfo.dsc" "${release_directory}/obs/"
cp "${release_directory}/../Project/OBS/PKGBUILD" "${release_directory}/obs/"

cp "${release_directory}/../debian/mediainfo.docs" "${release_directory}/obs/debian.mediainfo.docs"
cp "${release_directory}/../debian/mediainfo-gui.docs" "${release_directory}/obs/debian.mediainfo-gui.docs"
cp "${release_directory}/../debian/mediainfo-gui.install" "${release_directory}/obs/debian.mediainfo-gui.install"
cp "${release_directory}/../debian/mediainfo-gui.manpages" "${release_directory}/obs/debian.mediainfo-gui.manpages"
cp "${release_directory}/../debian/mediainfo-gui.pod" "${release_directory}/obs/debian.mediainfo-gui.pod"
cp "${release_directory}/../debian/mediainfo.install" "${release_directory}/obs/debian.mediainfo.install"
cp "${release_directory}/../debian/mediainfo.manpages" "${release_directory}/obs/debian.mediainfo.manpages"
cp "${release_directory}/../debian/mediainfo.pod" "${release_directory}/obs/debian.mediainfo.pod"
cp "${release_directory}/../debian/autoreconf" "${release_directory}/obs/debian.autoreconf"
cp "${release_directory}/../debian/changelog" "${release_directory}/obs/debian.changelog"
cp "${release_directory}/../debian/compat" "${release_directory}/obs/debian.compat"
cp "${release_directory}/../debian/control" "${release_directory}/obs/debian.control"
cp "${release_directory}/../debian/copyright" "${release_directory}/obs/debian.copyright"
cp "${release_directory}/../debian/rules" "${release_directory}/obs/debian.rules"
cp "${release_directory}/../debian/watch" "${release_directory}/obs/debian.watch"

cp "${release_directory}/source/mediainfo_${version}.tar.xz" "${release_directory}/obs/"
