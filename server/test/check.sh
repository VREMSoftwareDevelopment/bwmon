#!/bin/sh
#
#     Copyright (C) 2010 - 2026 VREM Software Development <VREMSoftwareDevelopment@gmail.com>
#
#     Licensed under the Apache License, Version 2.0 (the "License");
#     you may not use this file except in compliance with the License.
#     You may obtain a copy of the License at
#
#         http://www.apache.org/licenses/LICENSE-2.0
#
#     Unless required by applicable law or agreed to in writing, software
#     distributed under the License is distributed on an "AS IS" BASIS,
#     WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#     See the License for the specific language governing permissions and
#     limitations under the License.
#
# Bandwidth Monitor Router Check
# AsusWRT-Merlin Version
#
# The summary and raw modes are read-only: they report if the router has what bwmon.sh needs
# The probe mode creates and deletes the unused chain BWMON_CHECK to read the real rule format

# The check function calls the test functions through its arguments
# shellcheck disable=SC2317,SC2329

MODE=${1:-summary}
BWDIR=${2:-/opt/share/bwmon}
PUBLISHED_USAGE=/opt/share/www/bwmon/usage.db
BWMON_LOG=/opt/var/log/bwmon.log
LOCK_FILE=/tmp/bwmon.lock
PROBE_CHAIN=BWMON_CHECK
ZERO_MAC="00:00:00:00:00:00"
FAILED=0

display() {
  echo "Usage : $0 [summary|raw|probe] [path]"
  echo "  summary : PASS, FAIL, SKIP and INFO lines (default), read-only"
  echo "  raw     : also the command output that bwmon.sh reads, with IP and MAC addresses, read-only"
  echo "  probe   : creates and deletes the unused chain ${PROBE_CHAIN} to check the real rule format"
  echo "  path    : data folder of bwmon.sh (default /opt/share/bwmon)"
}

skip() {
  echo "SKIP : ${1}"
}

info() {
  echo "INFO : ${1}"
}

check() {
  DESCRIPTION=${1}
  shift
  if "$@" > /dev/null; then
    echo "PASS : ${DESCRIPTION}"
  else
    echo "FAIL : ${DESCRIPTION}"
    FAILED=1
  fi
}

has_tool() {
  type "${1}" > /dev/null 2>&1
}

first_line() {
  "$@" 2>&1 | sed -n '1p'
}

report_system() {
  info "date : $(date)"
  info "system : $(uname -a)"
  info "firmware : $(nvram get productid 2> /dev/null) $(nvram get buildno 2> /dev/null)"
  info "shell tools : $(first_line busybox)"
  info "iptables : $(first_line iptables --version)"
  info "ip6tables : $(first_line ip6tables --version)"
  info "ip : $(first_line ip -V)"
  info "bc : $(first_line bc -version)"
}

report_optional_tool() {
  if has_tool "${1}"; then
    info "optional tool ${1} is available"
  else
    info "optional tool ${1} is not available : ${2}"
  fi
}

check_tools() {
  for TOOL in bc awk sed grep cut tr date ip iptables nvram
  do
    check "tool ${TOOL} is available" has_tool "${TOOL}"
  done
  report_optional_tool ip6tables "IPv6 traffic is not counted"
  report_optional_tool cru "S80bwmon cannot schedule the updates"
  report_optional_tool fc "there is no Flow Cache to disable"
  check "bc accepts the -version option" bc -version
  check "awk compares fields with a -v variable" awk_compares_fields
}

awk_compares_fields() {
  [ "$(echo "a b c" | awk -v address="b" 'NF > 1 && ($(NF - 1) == address || $NF == address) { print $NF }')" = "c" ]
}

arp_rows_have_six_fields() {
  sed '1d' /proc/net/arp | awk 'NF != 6 || length($4) != 17 { bad = 1 } END { exit bad }'
}

check_arp_table() {
  check "/proc/net/arp is readable" [ -r /proc/net/arp ]
  check "/proc/net/arp rows have 6 fields with the MAC in field 4" arp_rows_have_six_fields
}

chain_is_first_rule() {
  ${1} -L FORWARD --line-numbers -n | awk '$1 == 1 && $2 == "RRDIPT" { found = 1 } END { exit !found }'
}

counter_rows_have_fields() {
  ${1} -L RRDIPT -vnx | awk -v minimum="${2}" 'NR > 2 && (NF < minimum || NF > 9) { bad = 1 } END { exit bad }'
}

addresses_have_no_prefix_length() {
  ${1} -L RRDIPT -vnx | awk -v any="${2}" '{ gsub(/\/128( |$)/, " ") } NR > 2 { for (i = NF - 1; i <= NF; i++) if ($i != any && $i ~ /\//) bad = 1 } END { exit bad }'
}

report_rules() {
  RULES=$(${1} -L RRDIPT -vnx | awk 'NR > 2 { count++ } END { print count + 0 }')
  FIELDS=$(${1} -L RRDIPT -vnx | awk 'NR > 2 { print NF; exit }')
  info "${1} RRDIPT has ${RULES} rules, with ${FIELDS:-no} fields in the first rule"
}

check_chain() {
  if ! ${1} -nL RRDIPT > /dev/null 2>&1; then
    skip "${1} has no RRDIPT chain, run 'bwmon.sh setup' first"
    return
  fi
  report_rules "${1}"
  check "${1} RRDIPT is the first FORWARD rule" chain_is_first_rule "${1}"
  check "${1} counter rows have ${4} fields" counter_rows_have_fields "${1}" "${2}"
  check "${1} host addresses have no prefix length, or /128 for IPv6" addresses_have_no_prefix_length "${1}" "${3}"
}

check_tables() {
  check "iptables lists the FORWARD chain" iptables -nL FORWARD
  check_chain iptables 9 "0.0.0.0/0" "9"
  if ! ip6tables -nL FORWARD > /dev/null 2>&1; then
    skip "ip6tables does not list the FORWARD chain, IPv6 traffic is not counted"
    return
  fi
  check_chain ip6tables 8 "::/0" "8 or 9"
}

ipv6_hosts() {
  ip -6 neigh show dev "${1}" 2> /dev/null \
    | awk '$1 !~ /^fe[89ab]/ { for (i = 2; i < NF; i++) if ($i == "lladdr") print $1, $(i + 1) }'
}

ipv6_hosts_have_mac() {
  ipv6_hosts "${1}" | awk 'length($2) != 17 { bad = 1 } END { exit bad }'
}

address_gives_mac() {
  FOUND_MAC=$(ip -6 neigh show "${1}" 2> /dev/null | awk '{ for (i = 2; i < NF; i++) if ($i == "lladdr") { print $(i + 1); exit } }')
  [ "${FOUND_MAC}" = "${2}" ]
}

check_ipv6_lookup() {
  FIRST_HOST=$(ipv6_hosts "${1}" | sed -n '1p')
  if [ -z "${FIRST_HOST}" ]; then
    skip "interface ${1} has no IPv6 host with a MAC, the MAC lookup is not checked"
    return
  fi
  # shellcheck disable=SC2086
  check "'ip -6 neigh show <address>' gives the MAC of the address" address_gives_mac ${FIRST_HOST}
}

check_neighbors() {
  check "nvram has lan_ifname" [ -n "${LAN_IFACE}" ]
  info "ARP table has $(grep -c "${LAN_IFACE}" /proc/net/arp) rows of interface ${LAN_IFACE}"
  if ! ip -6 neigh show dev "${LAN_IFACE}" > /dev/null 2>&1; then
    skip "'ip -6 neigh show dev ${LAN_IFACE}' does not work, IPv6 hosts are not found"
    return
  fi
  check "IPv6 hosts of interface ${LAN_IFACE} have a MAC of 17 characters" ipv6_hosts_have_mac "${LAN_IFACE}"
  check_ipv6_lookup "${LAN_IFACE}"
}

rows_have_fields() {
  tail -n "+$((${4} + 1))" "${1}" | awk -F"${2}" -v fields="${3}" 'NF != fields { bad = 1 } END { exit bad }'
}

# check_file file separator fields header_lines
check_file() {
  if [ ! -f "${1}" ]; then
    skip "${1} does not exist"
    return
  fi
  check "${1} rows have ${3} fields" rows_have_fields "${1}" "${2}" "${3}" "${4}"
}

check_data() {
  check_file "${BWDIR}/bwmonUsage.db" "," 7 0
  check_file "${BWDIR}/hosts.seen" " " 2 0
  check_file "${PUBLISHED_USAGE}" "," 8 1
}

has_cron_job() {
  cru l | grep -q "${1}"
}

check_schedule() {
  if ! has_tool cru; then
    skip "cru is not available, the cron jobs are not checked"
    return
  fi
  check "cron job bwmon_setup exists" has_cron_job bwmon_setup
  check "cron job bwmon_update exists" has_cron_job bwmon_update
}

report_arp_interfaces() {
  info "ARP rows for each interface : $(sed '1d' /proc/net/arp | awk '{ rows[$6]++ } END { for (name in rows) printf "%s %d  ", name, rows[name] }')"
  info "ARP rows with a zero MAC : $(grep -c "${ZERO_MAC}" /proc/net/arp)"
  info "interfaces that 'bwmon.sh setup' reads : '${LAN_IFACE}' and '${LAN1_IFACE}' (an empty name reads all ARP rows)"
}

# Prints "arp address" for each ARP row that bwmon.sh setup reads
setup_arp_hosts() {
  sed '1d' /proc/net/arp \
    | awk -v lan0="${LAN_IFACE}" -v lan1="${LAN1_IFACE}" 'lan1 == "" || index($0, lan0) || index($0, lan1) { print "arp", $1 }'
}

# Prints "rule source destination" for each RRDIPT rule
chain_rules() {
  iptables -L RRDIPT -vnx | awk 'NR > 2 { print "rule", $(NF - 1), $NF }'
}

report_rule_pairs() {
  { chain_rules; setup_arp_hosts; } | awk -v any="0.0.0.0/0" '
    $1 == "rule" && $2 == any { download[$3]++; host[$3] = 1 }
    $1 == "rule" && $3 == any { upload[$2]++; host[$2] = 1 }
    $1 == "arp" { arp[$2] = 1 }
    END {
      for (address in host) {
        hosts++
        if (download[address] != upload[address]) unpaired++
        if (download[address] > 1 || upload[address] > 1) duplicate++
        if (!(address in arp)) old++
      }
      for (address in arp) if (!(address in host)) missing++
      print "INFO : addresses with RRDIPT rules : " hosts + 0
      print "INFO : ARP hosts with no rule (expected 0 one minute after setup) : " missing + 0
      print "INFO : addresses with more than one rule pair (expected 0) : " duplicate + 0
      print "INFO : addresses with a different number of download and upload rules (expected 0) : " unpaired + 0
      print "INFO : addresses with rules that are not in the ARP table : " old + 0
    }'
}

report_ipv4_rules() {
  report_arp_interfaces
  if ! iptables -nL RRDIPT > /dev/null 2>&1; then
    skip "iptables has no RRDIPT chain, the rules are not compared with the ARP table"
    return
  fi
  report_rule_pairs
  info "bytes in the RRDIPT counters since the last update (0 or a low value can mean that traffic bypasses the chain) : $(iptables -L RRDIPT -vnx | awk 'NR > 2 { sum += $2 } END { printf "%.0f", sum }')"
}

neighbor_counts() {
  ip -6 neigh show dev "${1}" 2> /dev/null \
    | awk '{ total++ } /lladdr/ { mac++ } $1 ~ /^fe[89ab]/ { local++ } END { print total + 0 " total, " mac + 0 " with a MAC, " local + 0 " link-local" }'
}

# Rule rows start with the packet count
ip6tables_rule_format() {
  ip6tables -L -vnx 2> /dev/null | awk '
    $1 !~ /^[0-9]+$/ { next }
    { rules++ }
    $5 == "--" { opt++ }
    { for (i = 6; i <= NF; i++) if ($i ~ /:/ && $i !~ /\/0$/) { if ($i ~ /\/128$/) long++; else if ($i !~ /\//) short++ } }
    END { print rules + 0 " rules, " opt + 0 " with the opt column, " long + 0 " addresses with /128, " short + 0 " addresses with no prefix length" }'
}

installed_script_ipv6_lines() {
  if [ -f "${BWDIR}/bwmon.sh" ]; then
    grep -c "ip6tables" "${BWDIR}/bwmon.sh"
  else
    echo "no ${BWDIR}/bwmon.sh"
  fi
}

report_ipv6() {
  info "IPv6 mode (nvram ipv6_service) : $(nvram get ipv6_service 2> /dev/null)"
  info "IPv6 forwarding : $(cat /proc/sys/net/ipv6/conf/all/forwarding 2> /dev/null)"
  info "IPv6 neighbors of interface '${LAN_IFACE}' : $(neighbor_counts "${LAN_IFACE}")"
  info "IPv6 neighbors of interface '${LAN1_IFACE}' : $(neighbor_counts "${LAN1_IFACE}")"
  info "ip6tables rules in all chains : $(ip6tables_rule_format)"
  info "ip6tables lines in the installed bwmon.sh (0 means no IPv6 support) : $(installed_script_ipv6_lines)"
  info "Flow Cache : $(fc status 2> /dev/null | grep "Flow .*Learning" | sed 's/^ *//; s/ *:.*//' | tr '\n' ';')"
}

newest_record_age() {
  awk -F, -v now="$(date +%s)" '$7 > newest { newest = $7 } END { if (newest) printf "%d minutes", (now - newest) / 60; else print "no record" }' "${1}"
}

record_counts() {
  awk -F, -v month="$(date +'%Y-%m')" '
    { key = $1 "," toupper($2); if (seen[key]++) duplicate++ }
    $1 == month { current++ }
    END { print NR + 0 " records, " current + 0 " in " month ", " duplicate + 0 " with a repeated month and MAC (expected 0)" }' "${1}"
}

report_usage_records() {
  if [ ! -f "${BWDIR}/bwmonUsage.db" ]; then
    skip "${BWDIR}/bwmonUsage.db does not exist, the records are not counted"
    return
  fi
  info "bwmonUsage.db : $(record_counts "${BWDIR}/bwmonUsage.db")"
  info "age of the newest record (expected less than 30 minutes with traffic) : $(newest_record_age "${BWDIR}/bwmonUsage.db")"
}

file_age() {
  if [ -f "${1}" ]; then
    echo "$(( ($(date +%s) - $(date -r "${1}" +%s)) / 60 )) minutes"
  else
    echo "no file"
  fi
}

log_warnings() {
  if [ ! -f "${BWMON_LOG}" ]; then
    echo "no ${BWMON_LOG}"
  elif grep -q "WARNING" "${BWMON_LOG}"; then
    echo "$(grep -c "WARNING" "${BWMON_LOG}") lines, the last one on $(grep "WARNING" "${BWMON_LOG}" | sed -n '$p' | awk '{ print $1, $2, $3, $4, $5, $6 }')"
  else
    echo "0 lines"
  fi
}

lock_state() {
  if [ ! -f "${LOCK_FILE}" ]; then
    echo "no lock file"
  elif [ -d "/proc/$(cat "${LOCK_FILE}")" ]; then
    echo "lock file of a process that runs"
  else
    echo "lock file of a process that does not exist"
  fi
}

report_data() {
  report_usage_records
  info "age of the published usage.db (expected less than 30 minutes) : $(file_age "${PUBLISHED_USAGE}")"
  info "WARNING lines in the log : $(log_warnings)"
  info "lock : $(lock_state)"
}

probe_address_is_found() {
  ${1} -nL "${PROBE_CHAIN}" | awk -v address="${2}" '{ gsub(/\/128( |$)/, " ") } NF > 1 && ($(NF - 1) == address || $NF == address) { found = 1 } END { exit !found }'
}

# The same steps as read_counters and update in bwmon.sh
probe_download_rule_is_read() {
  ${1} -L "${PROBE_CHAIN}" -vnxZ -t filter \
    | awk '{ gsub(/\/128( |$)/, " ") } NF == 8 { print $1, $2, $3, $4, "--", $5, $6, $7, $8; next } { print }' \
    | awk -v any="${3}" -v address="${2}" '$8 == any && $9 == address { found = 1 } END { exit !found }'
}

probe_chain_is_absent() {
  ! ${1} -nL "${PROBE_CHAIN}" > /dev/null 2>&1
}

remove_probe_chain() {
  ${1} -F "${PROBE_CHAIN}" 2> /dev/null
  ${1} -X "${PROBE_CHAIN}" 2> /dev/null
}

# probe_tables command address any_address
probe_tables() {
  if ! ${1} -nL FORWARD > /dev/null 2>&1; then
    skip "${1} does not list the FORWARD chain, there is no probe"
    return
  fi
  remove_probe_chain "${1}"
  check "${1} creates the chain ${PROBE_CHAIN}" "${1}" -N "${PROBE_CHAIN}"
  check "${1} adds the download rule" "${1}" -I "${PROBE_CHAIN}" -d "${2}" -j RETURN
  check "${1} adds the upload rule" "${1}" -I "${PROBE_CHAIN}" -s "${2}" -j RETURN
  show "${1}" -L "${PROBE_CHAIN}" -vnx
  echo ""
  check "${1} lists ${2} as bwmon.sh adds it (if not, setup adds a rule pair each minute)" probe_address_is_found "${1}" "${2}"
  check "${1} counter row of ${2} is read by bwmon.sh (if not, the traffic is not saved)" probe_download_rule_is_read "${1}" "${2}" "${3}"
  remove_probe_chain "${1}"
  check "${1} chain ${PROBE_CHAIN} is deleted" probe_chain_is_absent "${1}"
}

report_probe() {
  echo "NOTE : the probe creates and deletes the chain ${PROBE_CHAIN}; no chain refers to it, thus no traffic goes through it"
  probe_tables iptables 198.51.100.1 "0.0.0.0/0"
  probe_tables ip6tables 2001:db8::1 "::/0"
}

show() {
  echo ""
  echo "--- $* ---"
  "$@" 2>&1
}

report_raw_output() {
  echo ""
  echo "NOTE : the output below has the IP and MAC addresses of your network"
  show cat /proc/net/arp
  show iptables -L FORWARD --line-numbers -n
  show iptables -L RRDIPT -vnx
  show ip6tables -L FORWARD --line-numbers -n
  show ip6tables -L RRDIPT -vnx
  show ip -6 neigh show
  show nvram get lan_ifname
  show nvram get lan1_ifname
}

case ${MODE} in
"summary" | "raw" | "probe" )
  ;;
*)
  display
  exit 1
  ;;
esac

finish() {
  echo ""
  if [ "${FAILED}" -ne 0 ]; then
    echo "Result : FAIL"
    exit 1
  fi
  echo "Result : PASS"
  exit 0
}

LAN_IFACE=$(nvram get lan_ifname 2> /dev/null)
LAN1_IFACE=$(nvram get lan1_ifname 2> /dev/null)

echo "Bandwidth Monitor Router Check"
report_system
if [ "${MODE}" = "probe" ]; then
  report_probe
  finish
fi
check_tools
check_arp_table
check_tables
report_ipv4_rules
check_neighbors
report_ipv6
check_data
report_data
check_schedule
[ "${MODE}" = "raw" ] && report_raw_output
finish
