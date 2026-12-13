#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cd -- "$(dirname -- "$(realpath -- "$0")")"
state=.monitor.pid
interval=600
cpu_sample() {
    awk '/^cpu / {total=0; for(i=2;i<=9;i++) total+=$i; print total, $5+$6; exit}' /proc/stat
}
collect() {
    local total1 idle1 total2 idle2 memory free used cpu disk load report
    read -r total1 idle1 < <(cpu_sample)
    sleep 1
    read -r total2 idle2 < <(cpu_sample)
    cpu=$(awk -v t1="$total1" -v t2="$total2" -v i1="$idle1" -v i2="$idle2" 'BEGIN {printf "%.2f", (t2>t1 ? 100*(1-(i2-i1)/(t2-t1)) : 0)}')
    read -r memory free used < <(awk '/^MemTotal:/ {t=$2} /^MemAvailable:/ {a=$2} END {printf "%d %d %.2f\n", t, a, 100*(t-a)/t}' /proc/meminfo)
    disk=$(df -P / | awk 'NR==2 {sub(/%$/, "", $5); print $5}')
    read -r load _ < /proc/loadavg
    report="system_report_$(date +%F).csv"
    if [[ ! -s "$report" ]]; then
        echo 'timestamp;all_memory;free_memory;%memory_used;%cpu_used;%disk_used;load_average_1m' >> "$report"
    fi
    printf '%s;%s;%s;%s;%s;%s;%s\n' "$(date '+%F %T')" "$memory" "$free" "$used" "$cpu" "$disk" "$load" >> "$report"
}
start_time() {
    [[ -r /proc/$1/stat ]] || return 1
    awk '{sub(/^.*\) /, ""); if ($1 == "Z") exit 1; print $20}' "/proc/$1/stat" 2>/dev/null
}
running() {
    [[ -f "$state" ]] || return 1
    read -r pid saved_start < "$state" || return 1
    [[ "$pid" =~ ^[1-9][0-9]*$ && "$saved_start" =~ ^[0-9]+$ ]] || return 1
    [[ $(start_time "$pid") == "$saved_start" ]]
}
if [[ $# -ne 1 ]]; then
    echo "Usage: $0 START|STOP|STATUS" >&2
    exit 1
fi
# Internal worker, launched only by START.
if [[ $1 == __worker ]]; then
    exec 8>.monitor.worker.lock
    flock -n 8 || exit 1
    sleeper=''
    trap 'if [[ -n $sleeper ]]; then kill "$sleeper" 2>/dev/null || true; fi; exit 0' TERM INT
    while true; do
        collect
        sleep "$interval" &
        sleeper=$!
        wait "$sleeper"
        sleeper=''
    done
fi
exec 9>.monitor.control.lock
flock -x 9
case $1 in
    START)
        if running; then
            echo "Already running (PID: $pid)"
            exit 0
        fi
        nohup bash "$(realpath -- "$0")" __worker </dev/null >>.monitor.log 2>&1 9>&- &
        pid=$!
        saved_start=$(start_time "$pid")
        printf '%s %s\n' "$pid" "$saved_start" > "$state"
        echo "Started (PID: $pid)"
        ;;
    STATUS)
        if running; then echo "Running (PID: $pid)"; else echo 'Not running'; fi
        ;;
    STOP)
        if running; then
            kill -TERM "$pid"
            for ((i=0; i<50; i++)); do
                running || break
                sleep 0.1
            done
            if running; then echo 'Process did not stop' >&2; exit 1; fi
            rm -f -- "$state"
            echo "Stopped (PID: $pid)"
        else
            rm -f -- "$state"
            echo 'Not running'
        fi
        ;;
    *) echo "Usage: $0 START|STOP|STATUS" >&2; exit 1 ;;
esac
