#!/bin/bash
# Two commands because Herdr cuts each one at 80 characters.
# The macOS memory and traffic readings come from herdr-macos-statusbar, see LICENSE-macos-statusbar.
set -u
export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C

fail() { echo "bar.sh: $1" >&2; exit 1; }

kib_to_gib() {
  local tenths=$((($1 * 10 + 524288) / 1048576))
  REPLY="$((tenths / 10)).$((tenths % 10))"
}

rate() {
  local tenths=$(($1 * 10 / 1048576))
  if ((tenths >= 10)); then REPLY="$((tenths / 10)).$((tenths % 10))M"; else REPLY="$(($1 / 1024))k"; fi
}

read_linux() {
  read -r load _ </proc/loadavg || fail "cannot read the load"
  cores=$(nproc) || fail "cannot count the cores"
  declare -A kib=()
  local name value
  while read -r name value _; do kib[${name%:}]=$value; done </proc/meminfo
  total=${kib[MemTotal]:?}
  used=$((total - ${kib[MemAvailable]:?}))
  swap_total=${kib[SwapTotal]:?}
  swap_used=$((swap_total - ${kib[SwapFree]:?}))
  word=normal
  if ((used * 20 > total * 19)); then word=critical; elif ((used * 10 > total * 9)); then word=warn; fi
}

read_macos() {
  local bytes pressure
  { read -r cores; read -r bytes; read -r pressure; read -r _ load _; } \
    < <(sysctl -n hw.ncpu hw.memsize kern.memorystatus_vm_pressure_level vm.loadavg)
  [[ -n ${load:-} ]] || fail "cannot read the load"
  total=$((bytes / 1024))
  case $pressure in 1) word=normal ;; 2) word=warn ;; 4) word=critical ;; *) fail "unknown memory pressure $pressure" ;; esac
  used=$(vm_stat | awk '
    /page size of/ { page = $8 }
    /^Anonymous pages/ { anonymous = $3 }
    /^Pages purgeable/ { purgeable = $3 }
    /^Pages wired down/ { wired = $4 }
    /^Pages occupied by compressor/ { compressed = $5 }
    END { printf "%.0f", (anonymous - purgeable + wired + compressed) * page / 1024 }')
  ((used > 0)) || fail "cannot read the memory"
  read -r swap_total swap_used < <(sysctl -n vm.swapusage | awk '{ printf "%.0f %.0f\n", $3 * 1024, $6 * 1024 }')
  [[ -n ${swap_used:-} ]] || fail "cannot read the swap"
}

machine() {
  "read_$system"
  local centiload=$((10#${load/./})) verdict=GO
  if [[ $word == critical ]] || ((centiload > cores * 200)); then verdict=WAIT
  elif [[ $word == warn ]] || ((centiload > cores * 100)); then verdict=BUSY; fi
  kib_to_gib "$used"; used=$REPLY
  kib_to_gib "$swap_used"; swap_used=$REPLY
  kib_to_gib "$swap_total"; swap_total=$REPLY
  echo "$verdict │ LOAD $load/$cores │ MEM $used/$(((total + 524288) / 1048576))G $word │ SWAP $swap_used/${swap_total}G"
}

interface_linux() { awk '$2 == "00000000" { print $1; exit }' /proc/net/route; }
interface_macos() { route -n get default 2>/dev/null | awk '/interface:/ { print $2 }'; }
bytes_linux() { echo "$(<"/sys/class/net/$1/statistics/rx_bytes") $(<"/sys/class/net/$1/statistics/tx_bytes")"; }
bytes_macos() { netstat -ibn -I "$1" | awk '/<Link#/ { print $(NF-4), $(NF-1); exit }'; }

net() {
  local interface rx tx down up
  interface=$("interface_$system")
  [[ -n $interface ]] || { echo offline; return; }
  read -r rx tx < <("bytes_$system" "$interface")
  sleep 1
  read -r down up < <("bytes_$system" "$interface")
  [[ -n $tx && -n $up ]] || fail "cannot read the traffic of $interface"
  rate $((down - rx)); down=$REPLY
  rate $((up - tx)); up=$REPLY
  echo "↓$down ↑$up"
}

case $(uname) in
  Linux) system=linux ;;
  Darwin) system=macos ;;
  *) fail "only macOS and Linux" ;;
esac
case "${1:-}" in
  machine|net) "$1" ;;
  *) fail "usage: bar.sh machine|net" ;;
esac
