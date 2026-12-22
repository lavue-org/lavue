#!/usr/bin/env bash
# the test files of the suite groups of test/__main__.py, i.e. the CI steps,
# used by run.sh and run_pixi.sh: testfiles <group> prints them, or
# test for all of them
testfiles() {
    local FILES
    case "$1" in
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
    	echo "unknown test group: $1" >&2 ; return 2 ;;
    esac
    if [ -n "$FILES" ]; then
	for f in $FILES; do echo "test/${f}_test.py"; done
    else
	echo test
    fi
}
