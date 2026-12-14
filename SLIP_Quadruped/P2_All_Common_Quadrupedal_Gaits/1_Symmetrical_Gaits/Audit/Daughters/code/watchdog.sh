#!/bin/bash
# watchdog.sh <fixed text in the MATLAB command line> <limit in GB>
# Kills the matching MATLAB process when its memory footprint passes the limit.
key="$1"; limit=$2; S=$(dirname "$0"); log=$S/log/watchdog.txt
for i in $(seq 1 60); do
  pid=$(ps -axo pid=,command= | grep -F -- "$key" | grep -F MATLAB_maca64 | grep -v -F watchdog | awk '{print $1}' | head -1)
  [ -n "$pid" ] && break; sleep 5
done
[ -z "$pid" ] && { echo "$(date) no process for $key" >> $log; exit 0; }
echo "$(date) watching $pid ($key), limit ${limit}G" >> $log
while kill -0 $pid 2>/dev/null; do
  mem=$(top -l 1 -pid $pid -stats mem | tail -1 | tr -d '+-' )
  num=${mem%[KMGB]*}; unit=${mem: -1}
  case $unit in G) gb=$num;; M) gb=$(echo "$num/1024" | bc -l);; *) gb=0;; esac
  if [ "$(echo "$gb > $limit" | bc)" = 1 ]; then
    echo "$(date) killing $pid at $mem" >> $log; kill $pid; exit 1
  fi
  sleep 20
done
echo "$(date) $pid ended" >> $log
