#!/bin/sh

set -e
cd mods/mapblock_template && luacheck .
cd ../eco_editor && luacheck .
cd ../eco_mapgen && luacheck .
cd ../eco_nodes && luacheck .
