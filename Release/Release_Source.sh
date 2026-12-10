#!/bin/bash

##  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 #
 #  Use of this source code is governed by a BSD-style license that can
 #  be found in the License.html file in the root of the source tree.
 ##

set -e # fail on any error

#-----------------------------------------------------------------------
# Setup
release_directory="$(realpath -- "$(dirname -- "${BASH_SOURCE[0]}")")"
version="$(<"${release_directory}/../Project/version.txt")"

temp_directory="$(mktemp -d)"
trap 'rm -rf -- "${temp_directory}"' EXIT

#-----------------------------------------------------------------------
# Source archives
pushd "${temp_directory}"
    mkdir MediaInfo
    cp -r "${release_directory}/.." MediaInfo

    # Remove what is not wanted
    rm -rf MediaInfo/.git*

    # Make source archives
    GZIP=-9 tar -cz --owner=root --group=root -f "mediainfo_${version}.tar.gz" MediaInfo
    BZIP=-9 tar -cj --owner=root --group=root -f "mediainfo_${version}.tar.bz2" MediaInfo
    XZ_OPT=-9e tar -cJ --owner=root --group=root -f "mediainfo_${version}.tar.xz" MediaInfo
popd

#-----------------------------------------------------------------------
# Dependencies for the AllInclusive/FromSource archives
pushd "${temp_directory}"
    cp -r "${release_directory}/../../ZenLib" ZenLib
    cp -r "${release_directory}/../../MediaInfoLib" MediaInfoLib

    # Remove what is not wanted (ZenLib)
    rm -rf ZenLib/.git*
    rm -rf ZenLib/debian
    rm -rf ZenLib/Project/OBS
    rm -rf ZenLib/Project/BCB ZenLib/Project/Coverity
    rm -rf ZenLib/Project/MSVC2022 ZenLib/Project/MSVC2026
    rm -rf ZenLib/Source/Doc ZenLib/Source/Example
    # Remove what is not wanted (MediaInfoLib)
    rm -rf MediaInfoLib/.git*
    rm -rf MediaInfoLib/debian
    rm -rf MediaInfoLib/Project/OBS
    rm -rf MediaInfoLib/Project/Solaris
    rm -rf MediaInfoLib/Project/MSCS2008 MediaInfoLib/Project/MSCS2010 MediaInfoLib/Project/MSJS MediaInfoLib/Project/MSVB MediaInfoLib/Project/MSVB2010
    rm -rf MediaInfoLib/Project/MSVC2022 MediaInfoLib/Project/MSVC2026
    rm -rf MediaInfoLib/Project/BCB MediaInfoLib/Project/Coverity MediaInfoLib/Project/Delphi MediaInfoLib/Project/Java MediaInfoLib/Project/NetBeans MediaInfoLib/Project/PureBasic
    mkdir -p Shared/Project/zlib
    mv MediaInfoLib/Project/zlib/Compile.sh Shared/Project/zlib

    # Autotools
    chmod +x ZenLib/Project/GNU/Library/autogen.sh
    pushd ZenLib/Project/GNU/Library
        ./autogen.sh
    popd
    chmod +x MediaInfoLib/Project/GNU/Library/autogen.sh
    pushd MediaInfoLib/Project/GNU/Library
        ./autogen.sh
    popd

    # Doxygen
    pushd MediaInfoLib/Source/Doc
        doxygen
    popd

    # zlib
    git clone --depth 1 https://github.com/MediaArea/zlib zlib
    rm -rf zlib/.git zlib/examples zlib/doc
    # zlib project files from MediaInfoLib
    mv MediaInfoLib/Project/zlib/projects zlib
    rm -rf MediaInfoLib/Project/zlib

    # WxWidgets
    wget -q https://github.com/wxWidgets/wxWidgets/releases/download/v3.1.0/wxWidgets-3.1.0.7z
    7z x "wxWidgets-3.1.0.7z" -owxWidgets > /dev/null

    # Brotli: C sources, project files and man pages only
    git clone --depth 1 https://github.com/MediaArea/brotli brotli
    find brotli -mindepth 1 -maxdepth 1 ! -name c ! -name Project ! -name CMakeLists.txt ! -name LICENSE ! -name README.md ! -name docs ! -name scripts ! -name tests -exec rm -rf {} +
    rm -rf brotli/tests/testdata
popd

#-----------------------------------------------------------------------
# CLI sources archive
pushd "${temp_directory}"
    mkdir MediaInfo_CLI_GNU_FromSource
    pushd MediaInfo_CLI_GNU_FromSource
        mkdir MediaInfo
        cp -r "${release_directory}/.." MediaInfo
        cp -r ../ZenLib .
        cp -r ../MediaInfoLib .
        cp -r ../Shared .
        cp -r ../brotli .

        # Script preparation
        mv MediaInfo/Project/GNU/CLI/AddThisToRoot_CLI_compile.sh CLI_Compile.sh
        chmod +x CLI_Compile.sh
        chmod +x MediaInfo/Project/GNU/CLI/autogen.sh
        chmod +x MediaInfo/Project/Mac/BR_extension_CLI.sh
        chmod +x MediaInfo/Project/Mac/Make_MI_dmg.sh
        chmod +x ZenLib/Project/GNU/Library/autogen.sh
        chmod +x MediaInfoLib/Project/GNU/Library/autogen.sh

        # Remove what is not wanted
        rm -rf MediaInfo/.git*
        rm -f MediaInfo/History_GUI.txt
        rm -rf MediaInfo/debian
        rm -rf MediaInfo/Project/GNU/GUI
        rm -rf MediaInfo/Project/WxWidgets
        rm -rf MediaInfo/Project/OBS MediaInfo/Project/Solaris
        rm -rf MediaInfo/Project/MSVC2022 MediaInfo/Project/MSVC2026
        rm -rf MediaInfo/Project/BCB MediaInfo/Project/QMake
        rm -f MediaInfo/Project/Mac/*_GUI.sh MediaInfo/Project/Mac/Prepare_for_Xcode.sh
        rm -rf MediaInfo/Source/GUI

        # Autotools
        pushd MediaInfo/Project/GNU/CLI
            ./autogen.sh
        popd
    popd

    # Make source archives
    GZIP=-9 tar -cz --owner=root --group=root -f "MediaInfo_CLI_${version}_GNU_FromSource.tar.gz" MediaInfo_CLI_GNU_FromSource
    BZIP=-9 tar -cj --owner=root --group=root -f "MediaInfo_CLI_${version}_GNU_FromSource.tar.bz2" MediaInfo_CLI_GNU_FromSource
    XZ_OPT=-9e tar -cJ --owner=root --group=root -f "MediaInfo_CLI_${version}_GNU_FromSource.tar.xz" MediaInfo_CLI_GNU_FromSource
popd

#-----------------------------------------------------------------------
# GUI sources archive
pushd "${temp_directory}"
    mkdir MediaInfo_GUI_GNU_FromSource
    pushd MediaInfo_GUI_GNU_FromSource
        mkdir MediaInfo
        cp -r "${release_directory}/.." MediaInfo
        cp -r ../ZenLib .
        cp -r ../MediaInfoLib .
        cp -r ../Shared .
        cp -r ../brotli .

        # Script preparation
        mv MediaInfo/Project/GNU/GUI/AddThisToRoot_GUI_compile.sh GUI_Compile.sh
        chmod +x GUI_Compile.sh
        chmod +x MediaInfo/Project/GNU/GUI/autogen.sh
        chmod +x MediaInfo/Project/Mac/BR_extension_GUI.sh
        chmod +x MediaInfo/Project/Mac/Prepare_for_Xcode.sh
        chmod +x MediaInfo/Project/Mac/Make_MI_dmg.sh
        chmod +x ZenLib/Project/GNU/Library/autogen.sh
        chmod +x MediaInfoLib/Project/GNU/Library/autogen.sh

        # WxWidgets build script
        mv MediaInfo/Project/WxWidgets Shared/Project

        # Remove what is not wanted
        rm -rf MediaInfo/.git*
        rm -f MediaInfo/History_CLI.txt
        rm -rf MediaInfo/debian
        rm -rf MediaInfo/Project/GNU/CLI
        rm -rf MediaInfo/Project/OBS MediaInfo/Project/Solaris
        rm -rf MediaInfo/Project/MSVC2022 MediaInfo/Project/MSVC2026
        rm -rf MediaInfo/Project/BCB
        rm -f MediaInfo/Project/Mac/*_CLI.sh

        # Autotools
        pushd MediaInfo/Project/GNU/GUI
            ./autogen.sh
        popd
    popd

    # Make source archives
    GZIP=-9 tar -cz --owner=root --group=root -f "MediaInfo_GUI_${version}_GNU_FromSource.tar.gz" MediaInfo_GUI_GNU_FromSource
    BZIP=-9 tar -cj --owner=root --group=root -f "MediaInfo_GUI_${version}_GNU_FromSource.tar.bz2" MediaInfo_GUI_GNU_FromSource
    XZ_OPT=-9e tar -cJ --owner=root --group=root -f "MediaInfo_GUI_${version}_GNU_FromSource.tar.xz" MediaInfo_GUI_GNU_FromSource
popd

#-----------------------------------------------------------------------
# All inclusive archive (Windows)
pushd "${temp_directory}"
    mkdir mediainfo_AllInclusive
    pushd mediainfo_AllInclusive
        mkdir MediaInfo
        cp -r "${release_directory}/.." MediaInfo
        cp -r "${release_directory}/../../ZenLib" ZenLib
        cp -r "${release_directory}/../../MediaInfoLib" MediaInfoLib
        cp -r "${temp_directory}/zlib" zlib
        cp -r "${temp_directory}/brotli" brotli
        cp -r "${temp_directory}/wxWidgets" wxWidgets

        # Remove what is not wanted
        rm -rf MediaInfo/.git*
        rm -rf MediaInfo/debian
        rm -rf MediaInfo/Project/OBS MediaInfo/Project/Mac MediaInfo/Project/Solaris
        rm -rf MediaInfoLib/.git*
        rm -rf MediaInfoLib/debian
        rm -rf MediaInfoLib/Project/OBS MediaInfoLib/Project/Solaris
        rm -rf MediaInfoLib/Project/zlib
        rm -rf ZenLib/.git*
        rm -rf ZenLib/debian
        rm -rf ZenLib/Project/OBS ZenLib/Project/Solaris
    popd

    7za a -t7z -mx=9 -bd "mediainfo_${version}_AllInclusive.7z" mediainfo_AllInclusive
popd

#-----------------------------------------------------------------------
# Copy the source packages to the source directory
mkdir "${release_directory}/source"
cp "${temp_directory}/mediainfo_${version}.tar.gz" "${release_directory}/source"
cp "${temp_directory}/mediainfo_${version}.tar.bz2" "${release_directory}/source"
cp "${temp_directory}/mediainfo_${version}.tar.xz" "${release_directory}/source"
cp "${temp_directory}/mediainfo_${version}_AllInclusive.7z" "${release_directory}/source"
cp "${temp_directory}/MediaInfo_CLI_${version}_GNU_FromSource.tar.gz" "${release_directory}/source"
cp "${temp_directory}/MediaInfo_CLI_${version}_GNU_FromSource.tar.bz2" "${release_directory}/source"
cp "${temp_directory}/MediaInfo_CLI_${version}_GNU_FromSource.tar.xz" "${release_directory}/source"
cp "${temp_directory}/MediaInfo_GUI_${version}_GNU_FromSource.tar.gz" "${release_directory}/source"
cp "${temp_directory}/MediaInfo_GUI_${version}_GNU_FromSource.tar.bz2" "${release_directory}/source"
cp "${temp_directory}/MediaInfo_GUI_${version}_GNU_FromSource.tar.xz" "${release_directory}/source"