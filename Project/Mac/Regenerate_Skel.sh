#!/bin/bash

set -e

script_directory="$(realpath "$(dirname "${BASH_SOURCE[0]}")")"

if [[ "${#@}" -ne 3 ]] ; then
    echo "Usage: ${0} <appname> <appkind> <version>" >&2
    exit 1
fi

appname="${1}"
appkind="$(echo "${2}" | awk '{print toupper($0)}')"
version="${3}"

. "${script_directory}/Osascript_${appkind}.sh"

dmg="${appname}_${appkind}_${version}_Mac.dmg"
device=$(hdiutil info | grep -B 1 "/Volumes/${appname}" | grep -E '^/dev/' | sed 1q | awk '{print $1}')

cleanup() {
    if [ -n "${device}" ] ; then
        hdiutil detach -force "${device}"
    fi
    rm -f "tmp-${dmg}"

    device=""
}
trap cleanup EXIT
cleanup

hdiutil convert "${dmg}" -format UDRW -o "tmp-${dmg}"
device=$(hdiutil attach -readwrite -noverify "tmp-${dmg}" | grep -E '^/dev/' | sed 1q | awk '{print $1}')

sleep 3

rm -f "/Volumes/${appname}/.DS_Store"
osascript_function
cp -fp "/Volumes/${appname}/.DS_Store" "${script_directory}/Skel/${appkind}/.DS_Store"
