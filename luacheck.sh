#!/bin/sh

set -e
cd mods/mapblock_template && luacheck .
cd ../eco_map && luacheck .
cd ../eco_mapgen && luacheck .
cd ../eco_nodes && luacheck .
