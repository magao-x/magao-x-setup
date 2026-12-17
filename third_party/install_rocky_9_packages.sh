#!/bin/bash
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
# For some reason (mirror sync?) some packages will occasionally fail to install
# because of a missing version of a dependency
INSTALL_OPTS="--setopt=timeout=300 --setopt=retries=10 --nobest --skip-broken -y"
source $DIR/../_common.sh
set -xuo pipefail

log_info "Make Extra Packages for Enterprise Linux available in /etc/yum.repos.d/"
if ! dnf config-manager -h >/dev/null; then
    dnf $INSTALL_OPTS install 'dnf-command(config-manager)' || exit 1
fi
log_info "Enabling CRB"
dnf config-manager --set-enabled crb || exit 1
log_info "Enabling EPEL repository"
dnf $INSTALL_OPTS install epel-release || exit 1
log_info "Clearing dnf cache"
dnf clean all || exit 1
log_info "Checking dnf for errors"
dnf check || exit 1
log_info "Checking dnf for updates"
dnf --setopt=timeout=300 --setopt=retries=10 check-update
log_info "Updating dnf packages"
dnf --setopt=timeout=300 --setopt=retries=10 update -y || exit 1
log_info "Done updating dnf packages"

# needed for (at least) git:
log_info "Installing Development Tools group"
dnf $INSTALL_OPTS groupinstall 'Development Tools' || exit 1

# needed for MagAO-X
dnf $INSTALL_OPTS install gcc-toolset-14 || exit 1

# Search /usr/local/lib by default for dynamic library loading
echo "/usr/local/lib" | tee /etc/ld.so.conf.d/local.conf || exit 1
ldconfig -v || exit 1

# Install build tools and utilities
if [[ "$VM_KIND" == none ]]; then
    log_info "Installing packages not needed in virtualized environments"
    # mlocate needs a background service that won't run in a container
    # age is used for secrets management but containers won't ship secrets
    dnf $INSTALL_OPTS install \
        kernel-devel \
        kernel-modules-extra \
        pciutils \
        lm_sensors \
        hddtemp \
        libusb-devel \
        libusbx-devel \
        usbutils \
        age \
    || exit 1
fi
if [[ "$VM_KIND" != *container* ]]; then
    log_info "Installing packages not needed in containers"
    dnf $INSTALL_OPTS install \
        mlocate \
        screen \
        nmap-ncat \
        openssh \
        chrony \
        ntfs-3g \
        podman \
        sl \
        cloc \
        nfs-utils \
    || exit 1
fi

dnf $INSTALL_OPTS install \
    gcc-gfortran \
    util-linux-user \
    passwd \
    cmake \
    vim \
    nano \
    wget \
    htop \
    zlib-devel \
    libudev-devel \
    ncurses-devel \
    readline-devel \
    pkgconfig \
    bison \
    flex \
    dialog \
    autossh \
    check-devel \
    subunit-devel \
    tmux \
    boost-devel \
    gsl \
    gsl-devel \
    cfitsio \
    cfitsio-devel \
    bc \
    gdb \
    yum-utils \
    which \
    sudo \
    sysstat \
    fuse \
    psmisc \
    nethogs \
    shadow-utils \
    rsync \
    lapack-devel \
    python \
    python3-psutil \
    fftw \
    fftw-devel \
    fftw-libs \
    fftw-libs-double \
    fftw-libs-single \
    fftw-libs-long \
    fftw-static \
    libubsan \
    libtsan \
    libasan \
    protobuf-devel \
    grpc grpc-devel \
|| exit 1

if [[ $(uname -m) == "x86_64" ]]; then
    dnf $INSTALL_OPTS install fftw-libs-quad || exit 1
else
    log_info "libfftw3-quad not available on $(uname -m) host"
fi


# For some reason, pkg-config doesn't automatically look here?
mkdir -p /etc/profile.d/ || exit 1
echo "export PKG_CONFIG_PATH=\${PKG_CONFIG_PATH-}:/usr/local/lib/pkgconfig" > /etc/profile.d/99-pkg-config.sh || exit 1
export PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

if [[ "$VM_KIND" == none ]]; then
    dnf --setopt=timeout=300 --setopt=retries=10 config-manager -y --add-repo https://pkgs.tailscale.com/stable/rhel/9/tailscale.repo || exit 1
    dnf $INSTALL_OPTS install tailscale || exit 1
    systemctl enable --now tailscaled || exit 1
else
    log_info "For containerized/virtualized environments, use Tailscale set up on the host side"
fi

# install postgresql 15 client for RHEL 9
dnf module install $INSTALL_OPTS postgresql:15/client || exit 1

if [[ "$MAGAOX_ROLE" == AOC ]]; then
    dnf $INSTALL_OPTS install nginx
    log_info "Installed nginx for AOC web UI"
fi
