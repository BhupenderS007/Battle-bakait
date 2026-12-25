#!/bin/bash
# Starts a real server and five separate client processes. Usage: tests/test_net.sh
cd "$(dirname "$0")/.."; P=$((20000 + RANDOM % 9000)); T=$(mktemp -d); G="${GODOT:-godot} --headless --path ."; mkdir $T/s
# short rounds so the whole match fits in the test
echo '{"game":{"balance":{"health":50,"round_seconds":20,"intro_frames":60,"round_end_frames":60}},"rooms":{"max_rooms":5,"maintenance":false}}' > $T/overrides.json
$G -- --server --port=$P --data-dir=$T > $T/server.log 2>&1 & S=$!; sleep 1.5; I=(); for r in host p2 p3 p4 p5; do XDG_DATA_HOME=$T/$r timeout 100 $G -s res://tests/net_client.gd -- port=$P role=$r file=$T/s > $T/$r.log 2>&1 & I+=($!); done
F=0; for i in ${I[@]}; do wait $i || F=1; done; kill $S; cat $T/{host,p2,p3,p4,p5}.log | grep -E "^(ok|FAIL|\[)|SCRIPT ERROR|at: .*gd"; grep -v "^Godot\|^$" $T/server.log; rm -r $T; [ $F = 0 ] && echo "network test passed" || { echo "network test FAILED"; exit 1; }
