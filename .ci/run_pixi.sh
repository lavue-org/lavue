#!/usr/bin/env bash

echo "run python3-lavue tests $1 with pixi"
# the test files of the group
. "$(dirname "$0")/testgroups.sh"
TESTS=$(testfiles "$1") || exit 2
# pytest.main with os._exit: the exit status of pytest without the exit
# handlers of the process, e.g. of pytango 10.0.2 with python 3.14, whose
# C++ static destructor crashes after the interpreter finalization
command="source .sh.sh ;  QT_QPA_PLATFORM=offscreen python -X faulthandler -c 'import os, sys, pytest; r = pytest.main(sys.argv[1:]); sys.stdout.flush(); sys.stderr.flush(); os._exit(int(r))' -v -p no:cacheprovider $(echo $TESTS)"
echo "$command"
docker exec ndts bash -c "$command"
