#!/bin/bash

function build_vm() {
    MACOS_VER=$1
    PACKER_BUILDER=$2
    OUT_DIR="./output-parallels-pvm"
    BUILD_AGENT_MODE="Parallels"
    PACKER_CONFIG="$HOME/packer-config.json"
    PACKER_LOGS="$HOME/packer-logs"
    IMAGES_DIR="$HOME/Parallels"

    if [[ -z "${DATEMARK-}" || "${#DATEMARK}" = "0" ]]; then DATEMARK=$(date +%Y-%m-%d-%H%M%S); fi

    if [[ "${PACKER_BUILDER}" = "" ]]; then
        PACKER_BUILDER="parallels-pvm"
    fi

    if [[ "${PACKER_BUILDER}" = "vmware-vmx" ]]; then
        IMAGES_DIR="$HOME/appveyor-images"
        OUT_DIR="${IMAGES_DIR}/macos-${MACOS_VER}-${DATEMARK}"
        BUILD_AGENT_MODE="VMware"
    fi

    [ -d "${OUT_DIR}" ] && rm -rf "${OUT_DIR}"
    mkdir -p "${PACKER_LOGS}"

    [ -f "${PACKER_CONFIG}" ] || { echo "File '${PACKER_CONFIG}' does not exist. Aborting"; return; }

    # the session is a secret: pass it in a private var file, never on the command line (anyone can read that with ps)
    SESSION_VARS=$(mktemp -t packer-session) || return 1
    trap 'rm -f "${SESSION_VARS}"' EXIT
    chmod 600 "${SESSION_VARS}"
    FASTLANE_SESSION="${FASTLANE_SESSION}" /usr/bin/python3 -c \
        'import json, os, sys; json.dump({"fastlaneSession": os.environ["FASTLANE_SESSION"]}, open(sys.argv[1], "w"))' \
        "${SESSION_VARS}" || { echo "Cannot write ${SESSION_VARS}. Aborting"; return 1; }

    export PACKER_LOG_PATH="${PACKER_LOGS}/${MACOS_VER}-${DATEMARK}.log"
    PACKER_LOG=1 packer build --only=${PACKER_BUILDER} "-var-file=${PACKER_CONFIG}" "-var-file=${SESSION_VARS}" \
        -var "macos_version=${MACOS_VER}" \
        -var "datemark=${DATEMARK}" \
        -var "images_directory=${IMAGES_DIR}" \
        -var "output_directory=${OUT_DIR}" \
        -var "build_agent_mode=${BUILD_AGENT_MODE}" \
        macos.json

    if [[ "${PACKER_BUILDER}" = "parallels-pvm" ]]; then
        VM_NAME="packer-${MACOS_VER}-${DATEMARK}"
        [ -d "${OUT_DIR}" ] && {
            # the exact name: earlier images of the same version are in ~/Parallels too
            mv -fv "${OUT_DIR}/${VM_NAME}.pvm" "$HOME/Parallels/" &&
            prlctl register "$HOME/Parallels/${VM_NAME}.pvm" ||
                { echo "failed to copy PVM. Aborting"; exit 1; }
            # Packer clones every disk of the template. An extra one, such as the macOS installer image a
            # template made from an IPSW keeps, is a file outside the VM: other hosts get no copy of it, and
            # every build VM there shows PRL_ERR_DISK_INVALID_PATH. Detach it now, while the image has no
            # snapshots: once it has one, Parallels refuses. --detach-only leaves the file alone.
            for d in $(prlctl list -i "${VM_NAME}" | awk '/^ *hdd[1-9] /{print $1}'); do
                prlctl set "${VM_NAME}" --device-del "${d}" --detach-only ||
                    { echo "cannot detach ${d} from ${VM_NAME}. Aborting"; exit 1; }
            done
        }
    fi
}

if [ -z "$1" ]; then
    echo "No macOS codename provided"
    exit 1
fi

if [ -z "$FASTLANE_SESSION" ]; then
    echo "FASTLANE_SESSION variable is not set"
    exit 1
fi

#build_vm "catalina"
#build_vm "mojave" "parallels-pvm"
build_vm "$1"
