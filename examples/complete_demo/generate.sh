#!/bin/sh
# Writes the files of the demo: sh generate.sh DIR. xfg-web --script runs it too, first on a folder of its own to see what it
# would write. XFG and XFG_DB say which xfg and which database. A model that breaks its own rules writes nothing.
set -e
XFG=${XFG:-xfg}
"$XFG" check
"$XFG" gen "$1"
# What the shell can't read isn't worth having.
sh -n "$1/build.sh"
