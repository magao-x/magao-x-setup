#!/bin/bash
SUDO="${SUDO:-sudo}"
if [[ "$EUID" != 0 ]]; then
    $SUDO bash $0 "$@"
    exit $?
fi
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source $DIR/../_common.sh

# Follows telemetry and user logs into the database (replaces the dbIngest INDI app)
if [[ $MAGAOX_ROLE == AOC || $MAGAOX_ROLE == ICC || $MAGAOX_ROLE == RTC ]]; then
    name=xtelemdb_ingest
    UNIT_PATH=/etc/systemd/system
    cp $DIR/../systemd_units/${name}.service $UNIT_PATH/${name}.service || exit 1
    OVERRIDE_PATH=$UNIT_PATH/${name}.service.d
    mkdir -p $OVERRIDE_PATH
    echo "[Service]" > $OVERRIDE_PATH/override.conf
    echo "Environment=\"MAGAOX_ROLE=$MAGAOX_ROLE\"" >> $OVERRIDE_PATH/override.conf
    log_success "Installed ${name}.service to $UNIT_PATH"
    systemctl daemon-reload || exit 1
    systemctl enable ${name}.service || exit 1
    systemctl restart ${name}.service || true
    log_success "Enabled ${name} service"
fi
