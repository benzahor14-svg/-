#!/bin/sh
# Needs rojo and lune on PATH. Produces EggEmpire.rbxl.
set -e
cd "$(dirname "$0")"
tmp=$(mktemp -d)
rojo build default.project.json -o "$tmp/base.rbxl"
lune run build/build.luau "$tmp/base.rbxl" EggEmpire.rbxl
rm -r "$tmp"
