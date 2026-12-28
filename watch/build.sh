#!/bin/sh
# ./build.sh        build bin/TimeTracker.prg for fr245m
# ./build.sh run    build, then run it in the simulator
# ./build.sh test   run the unit tests in the simulator
set -e
cd "$(dirname "$0")"
# The external drive gets macOS ._* metadata files, which monkeyc tries to compile.
find . -name "._*" -delete
SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
KEY="${CIQ_KEY:-$HOME/.garmin/developer_key.der}"
mkdir -p bin
"$SDK/bin/monkeyc" -d fr245m -f monkey.jungle -y "$KEY" -o bin/TimeTracker.prg -w
if [ "$1" = test ]; then
    "$SDK/bin/monkeyc" -d fr245m -f monkey.jungle -y "$KEY" -o bin/Test.prg -w --unit-test
    open "$SDK/bin/ConnectIQ.app"
    sleep 3
    "$SDK/bin/monkeydo" bin/Test.prg fr245m -t
elif [ "$1" = run ]; then
    open "$SDK/bin/ConnectIQ.app"
    sleep 3
    "$SDK/bin/monkeydo" bin/TimeTracker.prg fr245m
fi
