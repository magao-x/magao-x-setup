#!/bin/bash
SUDO="${SUDO:-sudo}"
# If not started as root, sudo yourself
if [[ "$EUID" != 0 ]]; then
    $SUDO bash -l $0 "$@"
    exit $?
fi
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source $DIR/../_common.sh
set -xu

# We use conda for environment management and this script installs
# it and normalizes permissions. It also configures pip and conda to prevent installing:
#   - qt - since it's used elsewhere in the instrument, we want distro libs rather than conda's
#   - orjson - unpatched vulnerabilities (as of 2026-12-14)
# (but, of course, a determined user could work around it)
MINIFORGE3_VERSION="26.1.1-3"
MINIFORGE3_INSTALLER="Miniforge3-$MINIFORGE3_VERSION-Linux-$(uname -m).sh"
MINIFORGE3_URL="https://github.com/conda-forge/miniforge/releases/download/$MINIFORGE3_VERSION/$MINIFORGE3_INSTALLER"
#
# conda
#
# n.b. CONDA_BASE is defined in _common.sh
cd /opt/MagAOX/vendor || exit 1
if [[ ! -d $CONDA_BASE ]]; then
    _cached_fetch "$MINIFORGE3_URL" $MINIFORGE3_INSTALLER || exit 1
    bash $MINIFORGE3_INSTALLER -b -p $CONDA_BASE || exit 1
    # Ensure magaox-dev can write to $CONDA_BASE or env creation will fail
    chown -R :$instrument_dev_group $CONDA_BASE || exit 1
    # set group and permissions such that only magaox-dev has write access
    chmod -R g=rwX $CONDA_BASE || exit 1
    find $CONDA_BASE -type d -exec chmod g+rwxs {} \; || exit 1

    # make it possible for users to make their own envs
    cat << 'EOF' | tee $CONDA_BASE/.condarc || exit 1
channels:
  - conda-forge
changeps1: false
disallowed_packages: [ qt, orjson ]
envs_dirs:
  - ~/data/conda/envs/
pkgs_dirs:
  - ~/data/conda/pkgs/
EOF

    # surprise, need to override it back for root
    cat << 'EOF' | tee /root/.condarc || exit 1
channels:
  - conda-forge
changeps1: false
disallowed_packages: [ qt, orjson ]
envs_dirs:
  - /opt/conda/envs/
pkgs_dirs:
  - /opt/conda/pkgs/
EOF
fi

# Block packages with known vulnerabilities from being installed by pip
# (conda installs are blocked by disallowed_packages in .condarc above)
cat << 'EOF2' | tee /etc/pip-constraints.txt || exit 1
orjson<0
EOF2
cat << 'EOF' | tee /etc/pip.conf || exit 1
[global]
constraint = /etc/pip-constraints.txt
EOF
