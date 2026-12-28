#!/bin/sh
# Generates C, Python and their build script from one model, runs that script, then changes the
# model and does it again. Usage: sh examples/codegen/test.sh
# Set XFG to an xfg that is already built to skip building one.
set -e
unset XFG_DB
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
if [ -n "$XFG" ]; then
    cp "$XFG" "$work/xfg"
else
    (cd "$here/../.." && blood build xfg.main -o "$work/xfg" > /dev/null)
fi
cd "$work"

expect() { # NAME FILE: compares FILE with stdin
    if diff - "$2"; then echo "ok: $1"; else echo "FAILED: $1"; exit 1; fi
}
build() { ./xfg gen out > /dev/null; sh out/build.sh > got.txt; }

./xfg init
./xfg import "$here"

build
expect "C and Python agree, everything in order" got.txt <<'X'
Let's build: "$HOME" stays as it is
{"name": "db1", "cores": 16}
{"name": "web1", "cores": 1, "port": 80}
{"label": "shop", "db": {"name": "db1", "cores": 16}, "web": {"name": "web1", "cores": 1, "port": 80}}
{"name": "web2", "cores": 1, "port": 8080}
X

# A new type and object: the build script has to pick up cache.c by itself.
./xfg isa types.cache types.server
./xfg isa types.cache.fields.megabytes kinds.int
./xfg set types.cache.fields.megabytes 64
./xfg isa fleet.cache1 types.cache
# A value that would break the code if it weren't quoted.
./xfg set fleet.cache1.fields.name 'a "b" \ c'"'"'s
%d \$(x) åäö'
# A new field on the base type reaches every type below it, where it is put.
./xfg isa types.host.fields.zone kinds.text
./xfg set types.host.fields.zone north
./xfg move types.host.fields.zone cores
# The site gets a cache. Both the type and the object were made after it, but are needed before.
./xfg isa types.site.fields.cache kinds.record
./xfg set 'types.site.fields.cache#of' types.cache
./xfg set types.site.fields.cache fleet.cache1
./xfg isa build builds.debug
build
expect "a changed model changes code and build" got.txt <<'X'
Let's build: "$HOME" stays as it is
{"name": "db1", "zone": "north", "cores": 16}
{"name": "web1", "zone": "north", "cores": 1, "port": 80}
{"name": "a \"b\" \\ c's\n%d $(x) åäö", "zone": "north", "cores": 1, "port": 80, "megabytes": 64}
{"label": "shop", "db": {"name": "db1", "zone": "north", "cores": 16}, "web": {"name": "web1", "zone": "north", "cores": 1, "port": 80}, "cache": {"name": "a \"b\" \\ c's\n%d $(x) åäö", "zone": "north", "cores": 1, "port": 80, "megabytes": 64}}
{"name": "web2", "zone": "north", "cores": 1, "port": 8080}
X
grep -q -- "'-O2' '-O0' '-g' .* cache\.c" out/build.sh
echo "ok: the build script has the new file and flags"

# kinds.port has a range, so the generated code checks it.
./xfg set fleet.web2.fields.port 70000
./xfg gen out > /dev/null
if sh out/build.sh > /dev/null 2> err.txt; then echo "FAILED: 70000 was accepted"; exit 1; fi
echo "web2: out of range" | expect "the generated check refuses port 70000" err.txt
