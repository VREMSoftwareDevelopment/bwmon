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

mac_in_seen_hosts() {
  grep "^${1} " "${SEENHOSTS}" 2> /dev/null | cut -f2 -d' ' | sed -n '1p'
}

find_mac() {
  FOUND_MAC=$(mac_in_arp_table "${1}")
  [ -n "${FOUND_MAC}" ] || FOUND_MAC=$(mac_in_seen_hosts "${1}")
  # shellcheck disable=SC2018,SC2019
  echo "${FOUND_MAC}" | tr 'a-z' 'A-Z'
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

update() {
  # Read and reset counters
  iptables -L RRDIPT -vnxZ -t filter > /tmp/traffic_$$.tmp
  SAVED_ADDRESSES=" "
  # Only the download rules of each IP have the source 0.0.0.0/0
  while read -r _PKTS _BYTES _TARGET _PROT _OPT _IFIN _IFOUT SOURCE DESTINATION
  do
    [ "${SOURCE}" = "0.0.0.0/0" ] || continue
    case "${SAVED_ADDRESSES}" in *" ${DESTINATION} "*) continue ;; esac
    save_traffic "${DESTINATION}"
    SAVED_ADDRESSES="${SAVED_ADDRESSES}${DESTINATION} "
  done < /tmp/traffic_$$.tmp
  rm -f /tmp/*_$$.tmp
}

add_rules() {
  # Add iptable rules (if non existing).
  if ! iptables -nL RRDIPT | awk -v address="${1}" '$4 == address || $5 == address { found = 1 } END { exit !found }'; then
    iptables -I RRDIPT -d "${1}" -j RETURN
    iptables -I RRDIPT -s "${1}" -j RETURN
  fi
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

create() {
  # Create the RRDIPT CHAIN (it doesn't matter if it already exists).
  iptables -N RRDIPT 2> /dev/null
  # Add the RRDIPT CHAIN to the FORWARD chain (if non existing).
  if ! iptables -L FORWARD --line-numbers -n | grep "RRDIPT" | grep "1" > /dev/null; then
    if iptables -L FORWARD -n | grep "RRDIPT" > /dev/null; then
      log "DEBUG : iptables chain misplaced, recreating it..."
      iptables -D FORWARD -j RRDIPT
    fi
    iptables -I FORWARD -j RRDIPT
  fi
  # For each host in the ARP table
  add_interface_hosts "${LAN0_IFACE}"
  add_interface_hosts "${LAN1_IFACE}"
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

case ${1} in
"setup" )
  create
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
