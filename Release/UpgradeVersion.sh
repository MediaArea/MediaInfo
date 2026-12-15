#!/bin/bash

##  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 #
 #  Use of this source code is governed by a BSD-style license that can
 #  be found in the License.html file in the root of the source tree.
 ##

set -e # fail on any error

#-----------------------------------------------------------------------
# Usage
usage () {
    echo "Usage: ${0} [--mil-version version] [--zl-version version] version"
    exit 1
}

if [ "${#}" -lt 1 ]; then
    usage
fi

mil_version=""
zl_version=""
version_new=""
while [ "${#}" -gt 0 ]; do
    case "${1}" in
        --mil-version)
            if [ "${#}" -lt 2 ]; then
                echo "Error: --mil-version requires a version"
                exit 1
            fi
            mil_version="${2}"
            shift 2
            ;;
        --zl-version)
            if [ "${#}" -lt 2 ]; then
                echo "Error: --zl-version requires a version"
                exit 1
            fi
            zl_version="${2}"
            shift 2
            ;;
        *)
            if [ -n "${version_new}" ]; then
                echo "Error: too many arguments"
                usage
            fi
            version_new="${1}"
            shift
            ;;
    esac
done

if [ -z "${version_new}" ]; then
    usage
fi

if ! [[ "${version_new}" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?(\.[0-9]+)?$ ]] ; then
    echo "Error: version must be in the format Major.Minor[.Build[.Patch]]"
    exit 1
fi

if [ -n "${mil_version}" ] && ! [[ "${mil_version}" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?(\.[0-9]+)?$ ]] ; then
    echo "Error: MediaInfoLib version must be in the format Major.Minor[.Build[.Patch]]"
    exit 1
fi

if [ -n "${zl_version}" ] && ! [[ "${zl_version}" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?(\.[0-9]+)?$ ]] ; then
    echo "Error: ZenLib version must be in the format Major.Minor[.Build[.Patch]]"
    exit 1
fi

#-----------------------------------------------------------------------
# Setup
release_directory="$(realpath -- "$(dirname -- "${BASH_SOURCE[0]}")")"
version_new_major="$(echo "${version_new}" | cut -d. -f1)"
version_new_minor="$(echo "${version_new}" | cut -d. -f2)"
version_new_build="$(echo "${version_new}" | cut -d. -f3)"
version_new_patch="$(echo "${version_new}" | cut -d. -f4)"
version_old="$(<"${release_directory}/../Project/version.txt")"
version_old_major="$(echo "${version_old}" | cut -d. -f1)"
version_old_minor="$(echo "${version_old}" | cut -d. -f2)"
version_old_build="$(echo "${version_old}" | cut -d. -f3)"
version_old_patch="$(echo "${version_old}" | cut -d. -f4)"

#-----------------------------------------------------------------------
# Processing versions with dots
files_dot=(
    "${release_directory}/../Project/version.txt"
    "${release_directory}/../Source/Common/Preferences.h"
    "${release_directory}/../Source/GUI/Qt/mainwindow.cpp"
    "${release_directory}/../Source/GUI/Android/app/src/main/res/values/strings.xml"
    "${release_directory}/../Source/GUI/Android/app/build.gradle"
    "${release_directory}/../Source/GUI/Cocoa/MediaInfo.xcodeproj/project.pbxproj"
    "${release_directory}/../Source/GUI/iOS/MediaInfo/Info.plist"
    "${release_directory}/../Project/GNU/CLI/configure.ac"
    "${release_directory}/../Project/GNU/GUI/configure.ac"
    "${release_directory}/../Project/GNU/GUI/mediainfo-gui.metainfo.xml"
    "${release_directory}/../Project/Snap/mediainfo/snapcraft.yaml"
    "${release_directory}/../Project/Snap/mediainfo-gui/snapcraft.yaml"
    "${release_directory}/../Project/Solaris/mkpkg"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_Stub.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_EvergreenStub.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_x64.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_i386.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_ARM64.nsi"
)

for file in "${files_dot[@]}" ; do
   sed -i "s/${version_old//./\\.}/${version_new}/g" "${file}"
done

#-----------------------------------------------------------------------
# Processing rc version4
files_rc=(
    "${release_directory}/../Source/CLI/MediaInfo_CLI.rc"
    "${release_directory}/../Source/WindowsShellExtension/Resource.rc"
    "${release_directory}/../Source/WindowsPackageHelper/Resource.rc"
    "${release_directory}/../Project/MSVC2022/GUI/MediaInfo_GUI.rc"
    "${release_directory}/../Project/MSVC2026/GUI/MediaInfo_GUI.rc"
    "${release_directory}/../Project/QMake/GUI/mediainfo-gui.rc"
    "${release_directory}/../Project/BCB/GUI/MediaInfo_GUI.cbproj"
)

for file in "${files_rc[@]}" ; do
    sed -i "s/${version_old_major}\.${version_old_minor}\.${version_old_build:-0}\.${version_old_patch:-0}/${version_new_major}.${version_new_minor}.${version_new_build:-0}.${version_new_patch:-0}/g" "${file}"
done

for file in "${files_rc[@]}" ; do
    sed -i "s/${version_old_major},${version_old_minor},${version_old_build:-0},${version_old_patch:-0}/${version_new_major},${version_new_minor},${version_new_build:-0},${version_new_patch:-0}/g" "${file}"
done

#-----------------------------------------------------------------------
# BCB project version components
bcb_project="${release_directory}/../Project/BCB/GUI/MediaInfo_GUI.cbproj"
sed -i "s|<VerInfo_MajorVer>${version_old_major}</VerInfo_MajorVer>|<VerInfo_MajorVer>${version_new_major}</VerInfo_MajorVer>|" "${bcb_project}"
sed -i "s|<VerInfo_MinorVer>${version_old_minor}</VerInfo_MinorVer>|<VerInfo_MinorVer>${version_new_minor}</VerInfo_MinorVer>|" "${bcb_project}"
sed -i "s|<VerInfo_Release>${version_old_build:-0}</VerInfo_Release>|<VerInfo_Release>${version_new_build:-0}</VerInfo_Release>|" "${bcb_project}"

#-----------------------------------------------------------------------
# MSIX manifests Major.Minor.<last 4 digits of patch>.0
uwp_major_old="$((10#${version_old_major}))"
uwp_minor_old="$((10#${version_old_minor}))"
uwp_patch_old="${version_old_build:-0}"
uwp_patch_old="${uwp_patch_old: -4}"
uwp_major_new="$((10#${version_new_major}))"
uwp_minor_new="$((10#${version_new_minor}))"
uwp_patch_new="${version_new_build:-0}"
uwp_patch_new="${uwp_patch_new: -4}"

files_uwp=(
    "${release_directory}/../Project/QMake/GUI/AppxManifest.xml"
    "${release_directory}/../Source/GUI/UWP/Package.appxmanifest"
    "${release_directory}/../Source/WindowsQtPackage/AppxManifest.xml"
    "${release_directory}/../Source/WindowsSparsePackage/MSIX/AppxManifest.xml"
)
for file in "${files_uwp[@]}" ; do
    sed -i "s/Version=\"${uwp_major_old}\.${uwp_minor_old}\.${uwp_patch_old}\.0\"/Version=\"${uwp_major_new}.${uwp_minor_new}.${uwp_patch_new}.0\"/g" "${file}"
done

sed -i "s/version=\"${uwp_major_old}\.${uwp_minor_old}\.${uwp_patch_old}\.0\"/version=\"${uwp_major_new}.${uwp_minor_new}.${uwp_patch_new}.0\"/g" \
    "${release_directory}/../Source/GUI/VCL/Manifest.manifest"

#-----------------------------------------------------------------------
# Processing nsi VERSION4
files_nsi=(
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_Stub.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_EvergreenStub.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_x64.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_i386.nsi"
    "${release_directory}/../Source/Install/MediaInfo_GUI_Windows_ARM64.nsi"
)

if [ -n "${version_new_patch}" ] ; then
    sed -i 's/!define PRODUCT_VERSION4 "${PRODUCT_VERSION}[0-9.]*"/!define PRODUCT_VERSION4 "${PRODUCT_VERSION}"/g' \
    "${files_nsi[@]}"
elif [ -n "${version_new_build}" ] ; then
    sed -i 's/!define PRODUCT_VERSION4 "${PRODUCT_VERSION}[0-9.]*"/!define PRODUCT_VERSION4 "${PRODUCT_VERSION}.0"/g' \
    "${files_nsi[@]}"
else
    sed -i 's/!define PRODUCT_VERSION4 "${PRODUCT_VERSION}[0-9.]*"/!define PRODUCT_VERSION4 "${PRODUCT_VERSION}.0.0"/g' \
    "${files_nsi[@]}"
fi

#-----------------------------------------------------------------------
# OBS packaging files (.spec, .dsc, PKGBUILD)
mediainfo_spec="${release_directory}/../Project/OBS/mediainfo.spec"
sed -i "s/%global mediainfo_version\(\s\+\)[0-9.-]\+/%global mediainfo_version\1${version_new}/" "${mediainfo_spec}"
sed -i "s/%global mediainfo_version_major\(\s\+\)[0-9]\+/%global mediainfo_version_major\1${version_new_major}/" "${mediainfo_spec}"
sed -i "s/%global mediainfo_version_minor\(\s\+\)[0-9]\+/%global mediainfo_version_minor\1${version_new_minor}/" "${mediainfo_spec}"

mediainfo_dsc="${release_directory}/../Project/OBS/mediainfo.dsc"
sed -i "s/^Version: [0-9.-]\+/Version: ${version_new}-1/" "${mediainfo_dsc}"
sed -i "s/^DEBTRANSFORM-TAR: mediainfo_[0-9.-]\+\.tar\.xz/DEBTRANSFORM-TAR: mediainfo_${version_new}.tar.xz/" "${mediainfo_dsc}"

mediainfo_pkgbuild="${release_directory}/../Project/OBS/PKGBUILD"
sed -i "s/^pkgver=[0-9.-]\+/pkgver=${version_new}/" "${mediainfo_pkgbuild}"

#-----------------------------------------------------------------------
# Android versionCode increment
android_build_gradle="${release_directory}/../Source/GUI/Android/app/build.gradle"
android_version_code="$(sed -n 's/^[[:space:]]*versionCode \([0-9]\+\).*/\1/p' "${android_build_gradle}" | head -1)"
android_version_code="$((android_version_code + 1))"
sed -i "s/versionCode [0-9]\+/versionCode ${android_version_code}/g" "${android_build_gradle}"

#-----------------------------------------------------------------------
# Update the release date in the metainfo file
date_YYYY_MM_DD="$(LC_ALL=C date -u +%Y-%m-%d)"
sed -i "s/date=\"[0-9-]\+\"/date=\"${date_YYYY_MM_DD}\"/g" \
    "${release_directory}/../Project/GNU/GUI/mediainfo-gui.metainfo.xml"

#-----------------------------------------------------------------------
# Update changelogs
date_rfc2822="$(LC_ALL=C date -u -R)"
debian_changelog="${release_directory}/../debian/changelog"
cat - <<EOF > "${debian_changelog}.new"
mediainfo (${version_new}-1) stable; urgency=medium

  * Update to version ${version_new}
  * See History_CLI.txt and History_GUI.txt for more info

 -- MediaArea CI <info@mediaarea.net>  ${date_rfc2822}

EOF

sed -i "1e cat ${debian_changelog}.new" "${debian_changelog}"
rm -f "${debian_changelog}.new"

date_rpm="$(LC_ALL=C date -u '+%a %b %e %Y' | sed 's/  / /g')"
rpm_changelog="${release_directory}/../Project/OBS/mediainfo.changes"
cat - <<EOF > "${rpm_changelog}.new"
* ${date_rpm} MediaArea CI <info@mediaarea.net> - ${version_new}
- Version ${version_new}
- See History.txt for more info

EOF

sed -i "1e cat ${rpm_changelog}.new" "${rpm_changelog}"
rm -f "${rpm_changelog}.new"

#-----------------------------------------------------------------------
# Update the required MediaInfoLib version
if [ -n "${mil_version}" ] ; then
    mil_version_major="$(echo "${mil_version}" | cut -d. -f1)"
    mil_version_minor="$(echo "${mil_version}" | cut -d. -f2)"
    mediainfo_spec="${release_directory}/../Project/OBS/mediainfo.spec"
    sed -i "s/%global libmediainfo_version\(\s\+\)[0-9.-]\+/%global libmediainfo_version\1${mil_version}/" "${mediainfo_spec}"
    sed -i "s/%global libmediainfo_version_major\(\s\+\)[0-9]\+/%global libmediainfo_version_major\1${mil_version_major:-0}/" "${mediainfo_spec}"
    sed -i "s/%global libmediainfo_version_minor\(\s\+\)[0-9]\+/%global libmediainfo_version_minor\1${mil_version_minor:-0}/" "${mediainfo_spec}"

    sed -i "s/libmediainfo-dev (>= [0-9.-]\+)/libmediainfo-dev (>= ${mil_version})/" \
        "${release_directory}/../Project/OBS/mediainfo.dsc"
    sed -i "s/libmediainfo>=[0-9.-]\+/libmediainfo>=${mil_version}/" \
        "${release_directory}/../Project/OBS/PKGBUILD"
    sed -i "s/libmediainfov=\"[0-9.-]*\"/libmediainfov=\"${mil_version}\"/" \
        "${release_directory}/../Project/OBS/obs_mediainfo"
    sed -i "s/libmediainfo-dev (>= [0-9.-]\+)/libmediainfo-dev (>= ${mil_version})/" \
        "${release_directory}/../debian/control"
    sed -i "s/libmediainfo0v5 (>= [0-9.-]\+)/libmediainfo0v5 (>= ${mil_version})/" \
        "${release_directory}/../debian/control"
fi

#-----------------------------------------------------------------------
# Update the required ZenLib version
if [ -n "${zl_version}" ] ; then
    zl_version_major="$(echo "${zl_version}" | cut -d. -f1)"
    zl_version_minor="$(echo "${zl_version}" | cut -d. -f2)"
    zl_version_release="$(echo "${zl_version}" | cut -d. -f3)"
    sed -i "s/%global libzen_version\(\s\+\)[0-9.-]\+/%global libzen_version\1${zl_version}/" "${mediainfo_spec}"
    sed -i "s/%global libzen_version_major\(\s\+\)[0-9]\+/%global libzen_version_major\1${zl_version_major:-0}/" "${mediainfo_spec}"
    sed -i "s/%global libzen_version_minor\(\s\+\)[0-9]\+/%global libzen_version_minor\1${zl_version_minor:-0}/" "${mediainfo_spec}"
    sed -i "s/%global libzen_version_release\(\s\+\)[0-9]\+/%global libzen_version_release\1${zl_version_release:-0}/" "${mediainfo_spec}"

    sed -i "s/libzen-dev (>= [0-9.-]\+)/libzen-dev (>= ${zl_version})/" \
        "${release_directory}/../Project/OBS/mediainfo.dsc"
    sed -i "s/libzen>=[0-9.-]\+/libzen>=${zl_version}/" \
        "${release_directory}/../Project/OBS/PKGBUILD"
    sed -i "s/libzenv=\"[0-9.-]*\"/libzenv=\"${zl_version}\"/" \
        "${release_directory}/../Project/OBS/obs_mediainfo"
    sed -i "s/libzen-dev (>= [0-9.-]\+)/libzen-dev (>= ${zl_version})/" \
        "${release_directory}/../debian/control"
    sed -i "s/libzen0v5 (>= [0-9.-]\+)/libzen0v5 (>= ${zl_version})/" \
        "${release_directory}/../debian/control"
fi
