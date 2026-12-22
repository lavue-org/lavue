#!/usr/bin/env bash

echo "run python3-lavue tests $2"
# the test files of the suite groups of test/__main__.py, i.e. the CI steps
case "$2" in
    basic)
	FILES="HidraImageSource ASAPOImageSource PyTineImageSource
	       EpicsImageSource" ;;
    basic2)
	FILES="NXSFileImageSource CommandLineArgumentH5Cpp FileWriterH5Cpp
	       ASAPOImageSourceH5Cpp HidraImageSourceH5Cpp H5CppWriter
	       FileWriterH5CppH5PY LavueController ZMQStreamImageSource" ;;
    basic3)
	FILES="CommandLineArgument FileWriterH5PY H5PYWriter
	       ASAPOImageSourceH5PY HidraImageSourceH5PY" ;;
    httpsource)
	FILES="HttpImageSource" ;;
    tangosource)
	FILES="TangoAttrImageSource" ;;
    tangofilesource)
	FILES="TangoFileImageSource" ;;
    generaltools)
	FILES="GeneralTool" ;;
    specializedtools)
	FILES="SpecializedTool" ;;
    diffractogram)
	FILES="DiffractogramTool" ;;
    all|"")
	FILES="" ;;
    *)
	echo "unknown test group: $2" ; exit 2 ;;
esac
TESTS="test"
if [ -n "$FILES" ]; then
    TESTS=$(for f in $FILES; do echo "test/${f}_test.py"; done)
fi

# coverage only with pytest-cov, e.g. not in ubuntu26.10py
COV=""
if docker exec ndts python3 -c "import pytest_cov" 2> /dev/null; then
    COV="--cov=lavuelib --cov-report=term-missing"
fi
# the processes of the container, grouped by the command with its first
# arguments: memory in MB, count and command, e.g. for left test servers
processes() {
    docker exec ndts ps -eo rss=,stat=,args= 2> /dev/null \
	| awk '$3 != "ps" {key=$3" "$4" "$5; if ($2 ~ /^Z/) key="<zombie> "$3;
		n[key]++; m[key]+=$1}
	       END {for (k in n) printf "%d %d %s\n", m[k]/1024, n[k], k}' \
	| sort -k3
}
# with TEST_MONITOR=1 the memory and the largest processes every minute,
# e.g. for a run killed by the OOM killer: pytest itself or left servers
monitor() {
    # the sleep killed with the monitor, as it keeps the output open
    trap 'kill $SLEEP 2> /dev/null; exit 0' TERM
    while true; do
	sleep 60 &
	SLEEP=$!
	wait $SLEEP
	echo "MEMORY $(date +%T): $(docker stats --no-stream --format '{{.MemUsage}}' ndts 2> /dev/null)," \
	     "processes: $(docker exec ndts ps -e --no-headers 2> /dev/null | wc -l)"
	processes | sort -rn | head -5 \
	    | awk '{printf "MEMORY   %6d MB %4d x", $1, $2; $1=$2=""; print substr($0, 1, 100)}'
    done
}
MONITOR=""
if [ "${TEST_MONITOR:-}" = 1 ]; then
    monitor &
    MONITOR=$!
fi
BEFORE=$(processes | awk '{$1=""; print}')
# -X faulthandler: the traceback of a crash, -v: the last test of a killed run,
# COVERAGE_FILE: the coverage data not in the checkout, e.g. not blocking
# git checkout gh-pages of the documentation steps
# pytest.main with os._exit: the exit status of pytest without the exit
# handlers of the process, e.g. of pytango 10.0.2 with python 3.14 in
# ubuntu26.04, whose C++ static destructor crashes after the interpreter
# finalization (status 139), or the Qt shutdown of lavue
RUNPYTEST='import os, sys, pytest; r = pytest.main(sys.argv[1:]); sys.stdout.flush(); sys.stderr.flush(); os._exit(int(r))'
docker exec -e COVERAGE_FILE=/tmp/.coverage -e DISPLAY=:99.0 ndts python3 -X faulthandler -c "$RUNPYTEST" -v -p no:cacheprovider $COV $TESTS
ERR=$?
[ -n "$MONITOR" ] && kill $MONITOR 2> /dev/null

# the processes started by the tests and still running, e.g. test servers
# which were not stopped
LEFT=$(processes | awk '{c=$2; $1=""; print}' | while read -r cnt cmd; do
    before=$(echo "$BEFORE" | awk -v c="$cmd" '{n=$1; $1=""; sub(/^ /, ""); if ($0 == c) print n}')
    [ "$cnt" -gt "${before:-0}" ] && echo "  $((cnt - ${before:-0})) x $cmd"
done)
if [ -n "$LEFT" ]; then
    echo "WARNING: processes left running after the tests:"
    echo "$LEFT"
fi

echo "ERROR: "$ERR

exit $ERR
