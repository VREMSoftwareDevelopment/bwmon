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
# Bandwidth Monitor
# AsusWRT-Merlin Version

display() {
  echo "Usage : $0 {setup|update|publish} path"
  echo "Parameters: "
  echo "  $0 setup path"
  echo "  $0 update path"
  echo "  $0 publish path"
  echo "Note: bc must be installed"
}

[ -z "${1}" ] && display && exit 1
[ -z "${2}" ] && display && exit 1
bc -version > /dev/null 2>&1 || { display; exit 1; }

LAN0_IFACE=$(nvram get lan_ifname)
LAN1_IFACE=$(nvram get lan1_ifname)
MACNAMES=$(nvram get custom_clientlist)
USERSFILE="/etc/hosts.dnsmasq"
[ -f "${USERSFILE}" ] || USERSFILE="/etc/dnsmasq/hosts/hosts"
[ -f "${USERSFILE}" ] || USERSFILE="/etc/hosts"
[ -f "${USERSFILE}" ] || USERSFILE="/dev/null"
MACNAMESFILE=${2}/macnames
USAGE_DB="bwmonUsage.db"
OUTPUT_DB="usage.db"
USAGEDB=${2}/${USAGE_DB}
OUTPUTDB=${2}/${OUTPUT_DB}
SEENHOSTS=${2}/hosts.seen
ZERO_MAC="00:00:00:00:00:00"
IPV6_RULE_LIMIT=200
DESTDB=/opt/share/www/bwmon/${OUTPUT_DB}
DESTLOG=/opt/var/log/bwmon.log

log() {
  echo "$(date)" "$USER" "$0" "$1" >> "${DESTLOG}"
  echo "$(date)" "$USER" "$0" "$1"
}

lock() {
  while [ -f /tmp/bwmon.lock ]; do
    if [ ! -d "/proc/$(cat /tmp/bwmon.lock)" ]; then
      log "WARNING : Lockfile detected but process $(cat /tmp/bwmon.lock) does not exist !"
      rm -f /tmp/bwmon.lock
    fi
    sleep 1
  done
  echo $$ > /tmp/bwmon.lock
}

unlock() {
  rm -f /tmp/bwmon.lock
}

usage() {
  # publish results
  # header
  echo "/*Bandwidth Monitor Data*/" > "${OUTPUTDB}"
  # details
  echo "${MACNAMES}" | sed 's/macnames=//' | tr '<' '\n' | tr '>' ',' > "${MACNAMESFILE}"
  while IFS=, read -r CURRENT_MONTH MAC IP USAGE_IN USAGE_OUT CREATE_TIME UPDATE_TIME
  do
    # shellcheck disable=SC2018,SC2019
    MACU=$(echo "$MAC" | tr 'a-z' 'A-Z')
    USER=$(awk -v address="${IP}" '$1 == address { print $2; exit }' "${USERSFILE}")
    if [ -z "$USER" ]; then
      USER=$(grep "${MAC}" "${MACNAMESFILE}" | cut -f1 -s -d',' )
      [ -z "$USER" ] && USER="${MAC}"
    fi
    echo "${CURRENT_MONTH},${IP},${MACU},${USER},${USAGE_IN},${USAGE_OUT},${CREATE_TIME},${UPDATE_TIME}" >> "${OUTPUTDB}"
  done < "${USAGEDB}"
  # footer
  mv -f "${OUTPUTDB}" "${DESTDB}"
}

mac_in_arp_table() {
  grep "^${1} " /proc/net/arp | tr -s ' ' | cut -f4 -d' ' | grep -v "${ZERO_MAC}" | sed -n '1p'
}

mac_in_neighbor_table() {
  ip -6 neigh show "${1}" 2> /dev/null | awk '{ for (i = 2; i < NF; i++) if ($i == "lladdr") { print $(i + 1); exit } }'
}

mac_in_seen_hosts() {
  grep "^${1} " "${SEENHOSTS}" 2> /dev/null | cut -f2 -d' ' | sed -n '1p'
}

find_mac() {
  case "${1}" in
    *:*) FOUND_MAC=$(mac_in_neighbor_table "${1}") ;;
    *) FOUND_MAC=$(mac_in_arp_table "${1}") ;;
  esac
  [ -n "${FOUND_MAC}" ] || FOUND_MAC=$(mac_in_seen_hosts "${1}")
  # shellcheck disable=SC2018,SC2019
  echo "${FOUND_MAC}" | tr 'a-z' 'A-Z'
}

# An IPv6 address does not replace the IPv4 address of a record
record_address() {
  case "${1},${2}" in
    *:*,*.*) echo "${2}" ;;
    *) echo "${1}" ;;
  esac
}

add_usage() {
  IP=${1}
  MACU=${2}
  IN=${3}
  OUT=${4}
  # log "DEBUG: New traffic for ${MACU} since last update : ${IN}k:${OUT}k"
  CURRENT_MONTH=$(date +'%Y-%m')
  LINE=$(grep "${CURRENT_MONTH},${MACU}" "${USAGEDB}")
  if [ -z "${LINE}" ]; then
    log "DEBUG: ${CURRENT_MONTH},${MACU} new month and host!"
    USAGE_IN=0
    USAGE_OUT=0
    CREATE_TIME=$(date +%s)
  else
    USAGE_IN=$(echo "${LINE}" | cut -f4 -s -d, )
    USAGE_OUT=$(echo "${LINE}" | cut -f5 -s -d, )
    CREATE_TIME=$(echo "${LINE}" | cut -f6 -s -d, )
    IP=$(record_address "${IP}" "$(echo "${LINE}" | cut -f3 -s -d, )")
  fi
  # log "DEBUG: Usage before: ${USAGE_IN}k:${USAGE_OUT}k"
  USAGE_IN=$(echo "${USAGE_IN}+${IN}" | bc)
  USAGE_OUT=$(echo "${USAGE_OUT}+${OUT}" | bc)
  # log "DEBUG: Usage after : ${USAGE_IN}k:${USAGE_OUT}k"
  UPDATE_TIME=$(date +%s)
  grep -v "${CURRENT_MONTH},${MACU}" "${USAGEDB}" > /tmp/db_$$.tmp
  mv /tmp/db_$$.tmp "${USAGEDB}"
  echo "${CURRENT_MONTH},${MACU},${IP},${USAGE_IN},${USAGE_OUT},${CREATE_TIME},${UPDATE_TIME}" >> "${USAGEDB}"
}

save_traffic() {
  BYTES_IN=0
  BYTES_OUT=0
  while read -r _PKTS BYTES _TARGET _PROT _OPT _IFIN _IFOUT SRC DST
  do
    [ "${DST}" = "${1}" ] && BYTES_IN="${BYTES_IN}+${BYTES}"
    [ "${SRC}" = "${1}" ] && BYTES_OUT="${BYTES_OUT}+${BYTES}"
  done < /tmp/traffic_$$.tmp
  TRAFFIC_IN=$(echo "(${BYTES_IN})/1000" | bc)
  TRAFFIC_OUT=$(echo "(${BYTES_OUT})/1000" | bc)
  [ "${TRAFFIC_IN}" -gt 0 ] || [ "${TRAFFIC_OUT}" -gt 0 ] || return
  TRAFFIC_MAC=$(find_mac "${1}")
  if [ -z "${TRAFFIC_MAC}" ]; then
    log "WARNING : No MAC for ${1}, traffic is not saved : ${TRAFFIC_IN}k:${TRAFFIC_OUT}k"
    return
  fi
  add_usage "${1}" "${TRAFFIC_MAC}" "${TRAFFIC_IN}" "${TRAFFIC_OUT}"
}

ipv6_available() {
  ip6tables -nL FORWARD > /dev/null 2>&1
}

tables_command() {
  case "${1}" in
    *:*) echo "ip6tables" ;;
    *) echo "iptables" ;;
  esac
}

read_counters() {
  iptables -L RRDIPT -vnxZ -t filter > /tmp/traffic_$$.tmp
  ipv6_available || return 0
  # ip6tables 1.4.15 leaves the opt column empty and adds /128 to a host address
  ip6tables -L RRDIPT -vnxZ -t filter 2> /dev/null \
    | awk '{ gsub(/\/128( |$)/, " ") } NF == 8 { print $1, $2, $3, $4, "--", $5, $6, $7, $8; next } { print }' >> /tmp/traffic_$$.tmp
}

is_any_address() {
  [ "${1}" = "0.0.0.0/0" ] || [ "${1}" = "::/0" ]
}

forget_host() {
  [ -f "${SEENHOSTS}" ] || return 0
  grep -v "^${1} " "${SEENHOSTS}" > "${SEENHOSTS}_$$.tmp"
  mv -f "${SEENHOSTS}_$$.tmp" "${SEENHOSTS}"
}

remove_rules() {
  while ip6tables -D RRDIPT -d "${1}" -j RETURN 2> /dev/null; do :; done
  while ip6tables -D RRDIPT -s "${1}" -j RETURN 2> /dev/null; do :; done
}

ipv6_addresses_without_traffic() {
  awk '$2 ~ /^[0-9]+$/ { for (i = 8; i <= 9; i++) if ($i ~ /:/ && $i != "::/0") bytes[$i] += $2 } END { for (address in bytes) if (bytes[address] == 0) print address }' /tmp/traffic_$$.tmp
}

ipv6_rule_count() {
  awk '$2 ~ /^[0-9]+$/ && $8 ~ /:/ { count++ } END { print count + 0 }' /tmp/traffic_$$.tmp
}

# Temporary IPv6 addresses change each day, their rules would increase without a limit
remove_unused_ipv6_rules() {
  [ "$(ipv6_rule_count)" -gt "${IPV6_RULE_LIMIT}" ] || return 0
  ipv6_addresses_without_traffic | while read -r ADDRESS
  do
    [ -z "$(mac_in_neighbor_table "${ADDRESS}")" ] || continue
    remove_rules "${ADDRESS}"
  done
}

# Only setup changes hosts.seen, thus update cannot overwrite a change of setup
forget_unused_ipv6_hosts() {
  [ -f "${SEENHOSTS}" ] || return 0
  # A failed listing must not look like a chain without rules
  IPV6_RULES=$(ip6tables -nL RRDIPT 2> /dev/null) || return 0
  {
    echo "${IPV6_RULES}" | awk '{ gsub(/\/128( |$)/, " ") } NF > 1 { print "known", $(NF - 1); print "known", $NF }'
    ip -6 neigh show 2> /dev/null | awk '/lladdr/ { print "known", $1 }'
    awk '$1 ~ /:/ { print "seen", $1 }' "${SEENHOSTS}"
  } | awk '$1 == "known" { known[$2] = 1 } $1 == "seen" && !($2 in known) { print $2 }' | while read -r ADDRESS
  do
    forget_host "${ADDRESS}"
  done
}

update() {
  # Read and reset counters
  read_counters
  SAVED_ADDRESSES=" "
  # Only the download rules of each IP have the source 0.0.0.0/0 or ::/0
  while read -r _PKTS _BYTES _TARGET _PROT _OPT _IFIN _IFOUT SOURCE DESTINATION
  do
    is_any_address "${SOURCE}" || continue
    case "${SAVED_ADDRESSES}" in *" ${DESTINATION} "*) continue ;; esac
    save_traffic "${DESTINATION}"
    SAVED_ADDRESSES="${SAVED_ADDRESSES}${DESTINATION} "
  done < /tmp/traffic_$$.tmp
  remove_unused_ipv6_rules
  rm -f /tmp/*_$$.tmp
}

add_rules() {
  # Add iptable rules (if non existing).
  TABLES=$(tables_command "${1}")
  RULES=$(${TABLES} -nL RRDIPT | awk -v address="${1}" '{ gsub(/\/128( |$)/, " ") } NF > 1 && $NF == address { download = 1 } NF > 1 && $(NF - 1) == address { upload = 1 } END { print download + 0, upload + 0 }')
  [ "${RULES% *}" = "1" ] || ${TABLES} -I RRDIPT -d "${1}" -j RETURN
  [ "${RULES#* }" = "1" ] || ${TABLES} -I RRDIPT -s "${1}" -j RETURN
}

remember_host() {
  [ "${2}" = "${ZERO_MAC}" ] && return
  grep "^${1} ${2}$" "${SEENHOSTS}" > /dev/null 2>&1 && return
  # The temporary file is not in /tmp because mv is atomic only inside one file system
  { grep -v "^${1} " "${SEENHOSTS}" 2> /dev/null; echo "${1} ${2}"; } > "${SEENHOSTS}_$$.tmp"
  mv -f "${SEENHOSTS}_$$.tmp" "${SEENHOSTS}"
}

add_interface_hosts() {
  sed '1d' /proc/net/arp | grep "${1}" | while read -r IP _TYPE _FLAGS MAC _MASK _IFACE
  do
    add_rules "${IP}"
    remember_host "${IP}" "${MAC}"
  done
}

add_interface_ipv6_hosts() {
  [ -n "${1}" ] || return 0
  # Link-local traffic does not go through the FORWARD chain
  ip -6 neigh show dev "${1}" 2> /dev/null \
    | awk '$1 !~ /^fe[89ab]/ { for (i = 2; i < NF; i++) if ($i == "lladdr") print $1, $(i + 1) }' \
    | while read -r IP MAC
  do
    add_rules "${IP}"
    remember_host "${IP}" "${MAC}"
  done
}

create_chain() {
  # Create the RRDIPT CHAIN (it doesn't matter if it already exists).
  ${1} -N RRDIPT 2> /dev/null
  # Add the RRDIPT CHAIN to the FORWARD chain (if non existing).
  if ! ${1} -L FORWARD --line-numbers -n | grep "RRDIPT" | grep "1" > /dev/null; then
    if ${1} -L FORWARD -n | grep "RRDIPT" > /dev/null; then
      log "DEBUG : ${1} chain misplaced, recreating it..."
      ${1} -D FORWARD -j RRDIPT
    fi
    ${1} -I FORWARD -j RRDIPT
  fi
}

create() {
  create_chain iptables
  # For each host in the ARP table
  add_interface_hosts "${LAN0_IFACE}"
  add_interface_hosts "${LAN1_IFACE}"
  ipv6_available || return 0
  create_chain ip6tables
  # For each host in the IPv6 neighbor table
  add_interface_ipv6_hosts "${LAN0_IFACE}"
  add_interface_ipv6_hosts "${LAN1_IFACE}"
  forget_unused_ipv6_hosts
}

fcdisable() {
  if (type fc >/dev/null 2>&1 || command -v fc >/dev/null 2>&1); then
    if fc status > /dev/null 2>&1; then
      log "Flow Cache will be disabled ..."
      fc disable
      fc flush
    fi
  fi
}

flow_cache_enabled() {
  fc status 2> /dev/null | grep -E "Flow (Ucast )?Learning Enabled" > /dev/null
}

case ${1} in
"setup" )
  create
  flow_cache_enabled && fcdisable
  ;;
"update" )
  log "INFO: Running update - ${USAGEDB} ${OUTPUTDB} ${USERSFILE}"
  fcdisable
  lock
  update
  usage
  unlock
  ;;
"publish" )
  log "INFO: Running publish - ${USAGEDB} ${OUTPUTDB} ${USERSFILE}"
  lock
  usage
  unlock
  ;;
*)
  display
  exit 1
  ;;
esac

exit 0 
