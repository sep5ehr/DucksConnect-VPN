#!/bin/sh
# Starts the core. The data folder is the volume /var/lib/ducksconnect.
# The first start opens the panel and the proxy to the network
# (ducksconnect-core -setup-server) and prints the logins.
set -eu

data=/var/lib/ducksconnect
mkdir -p "$data"
if [ ! -f "$data/config.json" ]; then
  ducksconnect-core -data-dir "$data" -setup-server=-
fi
exec ducksconnect-core -plain -data-dir "$data"
