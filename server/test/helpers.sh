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
# Helper functions of the server/bwmon.sh tests, the test_*.sh files load them

# shellcheck disable=SC2034

TEST_DIRECTORY=$(cd "$(dirname "${0}")" && pwd) || exit 1
BWMON="${TEST_DIRECTORY}/../bwmon.sh"
PATH="${TEST_DIRECTORY}/stubs:${PATH}"

WORK_DIRECTORY=/tmp/bwmon_test
DATA_DIRECTORY=${WORK_DIRECTORY}/data
USAGE_RECORDS=${DATA_DIRECTORY}/bwmonUsage.db
SEEN_HOSTS=${DATA_DIRECTORY}/hosts.seen
STANDARD_OUTPUT=${WORK_DIRECTORY}/stdout
STANDARD_ERROR=${WORK_DIRECTORY}/stderr
PUBLISHED_USAGE=/opt/share/www/bwmon/usage.db
LOG_FILE=/opt/var/log/bwmon.log
USER_NAMES=/etc/hosts.dnsmasq

DEVICE_IP=172.17.0.5
DEVICE_MAC=02:00:00:00:00:0A
OTHER_IP=172.17.0.50
OTHER_MAC=02:00:00:00:00:0B
CONTAINED_IP=10.1.1.5
CONTAINING_IP=10.10.1.115
NEW_MAC=02:00:00:00:00:0C
IPV6_INTERFACE=lan6
DEVICE_IPV6=2001:db8::5
OTHER_IPV6=2001:db8::50
LINK_LOCAL_IPV6=fe80::5
ZERO_MAC=00:00:00:00:00:00
CREATE_TIME=1700000000
ABSENT_PROCESS=3999999
export FLOW_CACHE_STATE=${WORK_DIRECTORY}/flow_cache

PASSED=0
FAILED=0

fail() {
  echo "${1}"
  exit 1
}

fail_arrangement() {
  fail "broken arrangement: ${1}"
}

to_upper_case() {
  tr '[:lower:]' '[:upper:]'
}

tables_command() {
  case "${1}${2}" in
    *:*) echo "ip6tables" ;;
    *) echo "iptables" ;;
  esac
}

any_address() {
  case "${1}" in
    *:*) echo "::/0" ;;
    *) echo "0.0.0.0/0" ;;
  esac
}

reset_environment() {
  unset IP6TABLES_ABSENT IP6TABLES_LISTING_FAILS IP6TABLES_OLD_FORMAT NVRAM_LAN1_IFNAME FLOW_CACHE_UNICAST_LABEL
  iptables -N RRDIPT 2> /dev/null
  iptables -F RRDIPT
  ip6tables -N RRDIPT 2> /dev/null
  ip6tables -F RRDIPT
  ip -6 neigh flush dev "${IPV6_INTERFACE}" nud all 2> /dev/null
  ip neigh del "${DEVICE_IP}" dev eth0 2> /dev/null
  ip neigh del "${OTHER_IP}" dev eth0 2> /dev/null
  ip neigh del "${CONTAINED_IP}" dev eth0 2> /dev/null
  ip neigh del "${CONTAINING_IP}" dev eth0 2> /dev/null
  rm -rf "${WORK_DIRECTORY}"
  rm -f "${LOG_FILE}" "${PUBLISHED_USAGE}" "${USER_NAMES}" /tmp/bwmon.lock
  mkdir -p "${DATA_DIRECTORY}"
  touch "${USAGE_RECORDS}" "${LOG_FILE}"
}

arp_flags_and_mac() {
  awk -v address="${1}" '$1 == address { print $3, $4 }' /proc/net/arp
}

require_arp_entry() {
  ACTUAL_ENTRY=$(arp_flags_and_mac "${1}" | to_upper_case)
  EXPECTED_ENTRY=$(echo "${2}" | to_upper_case)
  [ "${ACTUAL_ENTRY}" = "${EXPECTED_ENTRY}" ] || fail_arrangement "ARP entry of ${1} is '${ACTUAL_ENTRY}', expected '${EXPECTED_ENTRY}'"
}

connect_device() {
  ip neigh replace "${1}" lladdr "${2}" dev eth0 nud permanent
  require_arp_entry "${1}" "0x6 ${2}"
}

remove_device() {
  ip neigh del "${1}" dev eth0
  require_arp_entry "${1}" ""
}

add_departed_device() {
  connect_device "${1}" "${2}"
  ip neigh change "${1}" dev eth0 nud failed
  require_arp_entry "${1}" "0x0 ${2}"
}

add_unanswered_address() {
  ip neigh add "${1}" dev eth0 nud failed
  require_arp_entry "${1}" "0x0 ${ZERO_MAC}"
}

neighbor_mac() {
  ip -6 neigh show "${1}" | awk '{ for (i = 2; i < NF; i++) if ($i == "lladdr") print $(i + 1) }'
}

require_neighbor_mac() {
  ACTUAL_MAC=$(neighbor_mac "${1}" | to_upper_case)
  [ "${ACTUAL_MAC}" = "${2}" ] || fail_arrangement "neighbor MAC of ${1} is '${ACTUAL_MAC}', expected '${2}'"
}

connect_ipv6_device() {
  ip -6 neigh replace "${1}" lladdr "${2}" dev "${IPV6_INTERFACE}" nud permanent
  require_neighbor_mac "${1}" "${2}"
}

remove_ipv6_device() {
  ip -6 neigh del "${1}" dev "${IPV6_INTERFACE}"
  require_neighbor_mac "${1}" ""
}

set_rule_counter() {
  TABLES=$(tables_command "${1}" "${2}")
  RULE_NUMBER=$(${TABLES} -nL RRDIPT --line-numbers | awk -v source="${1}" -v destination="${2}" '$5 == source && $6 == destination { print $1 }')
  if [ -n "${RULE_NUMBER}" ]; then
    ${TABLES} -R RRDIPT "${RULE_NUMBER}" -s "${1}" -d "${2}" -c 10 "${3}" -j RETURN
  else
    ${TABLES} -I RRDIPT -s "${1}" -d "${2}" -c 10 "${3}" -j RETURN
  fi
  ACTUAL_BYTES=$(${TABLES} -L RRDIPT -vnx | awk -v source="${1}" -v destination="${2}" '$8 == source && $9 == destination { print $2 }')
  [ "${ACTUAL_BYTES}" = "${3}" ] || fail_arrangement "counter from ${1} to ${2} is '${ACTUAL_BYTES}', expected '${3}'"
}

set_traffic() {
  ANY_ADDRESS=$(any_address "${1}")
  set_rule_counter "${ANY_ADDRESS}" "${1}" "${2}"
  set_rule_counter "${1}" "${ANY_ADDRESS}" "${3}"
}

add_user_name() {
  echo "${1} ${2}" >> "${USER_NAMES}"
}

add_usage_record() {
  echo "$(date +'%Y-%m'),${2},${1},${3},${4},${CREATE_TIME},${CREATE_TIME}" >> "${USAGE_RECORDS}"
}

# run_script script arguments...
run_script() {
  SCRIPT=${1}
  shift
  if [ -z "${TRACE_FILE}" ]; then
    sh "${SCRIPT}" "$@" > "${STANDARD_OUTPUT}" 2> "${STANDARD_ERROR}"
    return
  fi
  # shellcheck disable=SC2016
  PS4='+bwmon:${LINENO}: ' sh -x "${SCRIPT}" "$@" > "${STANDARD_OUTPUT}" 2> "${STANDARD_ERROR}.trace"
  SCRIPT_STATUS=${?}
  grep -o '+bwmon:[0-9]*' "${STANDARD_ERROR}.trace" | cut -d: -f2 >> "${TRACE_FILE}.${SCRIPT##*/}"
  grep -v '^+bwmon:' "${STANDARD_ERROR}.trace" > "${STANDARD_ERROR}"
  return "${SCRIPT_STATUS}"
}

run_bwmon() {
  run_script "${BWMON}" "${1}" "${DATA_DIRECTORY}"
}

setup_bwmon() {
  run_bwmon setup || fail_arrangement "setup gives exit code ${?}"
}

assert_usage() {
  RECORD=$(grep -F ",${2}," "${USAGE_RECORDS}")
  [ -n "${RECORD}" ] || fail "no record for ${2} in bwmonUsage.db"
  EXPECTED_RECORD="$(date +'%Y-%m'),${2},${1},${3},${4}"
  [ "$(echo "${RECORD}" | cut -d, -f1-5)" = "${EXPECTED_RECORD}" ] || fail "record is '${RECORD}', expected '${EXPECTED_RECORD}'"
}

assert_no_usage() {
  ! grep -qF ",${1}," "${USAGE_RECORDS}" || fail "unexpected record for ${1} in bwmonUsage.db"
}

assert_no_warning() {
  ! grep -q "WARNING" "${LOG_FILE}" || fail "unexpected WARNING in the log"
}

assert_seen_mac() {
  [ -f "${SEEN_HOSTS}" ] || fail "hosts.seen does not exist"
  SEEN_LINES=$(grep "^${1} " "${SEEN_HOSTS}" | to_upper_case)
  EXPECTED_LINES=$(echo "${1} ${2}" | to_upper_case)
  [ "${SEEN_LINES}" = "${EXPECTED_LINES}" ] || fail "hosts.seen has '${SEEN_LINES}' for ${1}, expected '${EXPECTED_LINES}'"
}

require_seen_mac() {
  SEEN_PROBLEM=$(assert_seen_mac "${1}" "${2}") || fail_arrangement "${SEEN_PROBLEM}"
}

enable_flow_cache() {
  fc enable
  [ "$(cat "${FLOW_CACHE_STATE}")" = "Enabled" ] || fail_arrangement "the fc stub does not enable the Flow Cache"
}

assert_flow_cache_is_disabled() {
  [ "$(cat "${FLOW_CACHE_STATE}")" = "Disabled" ] || fail "the Flow Cache is '$(cat "${FLOW_CACHE_STATE}")', expected 'Disabled'"
  grep -q "Flow Cache will be disabled" "${LOG_FILE}" || fail "no message about the Flow Cache in the log"
}

count_rules() {
  $(tables_command "${1}" "${2}") -nL RRDIPT | awk -v source="${1}" -v destination="${2}" '$4 == source && $5 == destination { count++ } END { print count + 0 }'
}

assert_rule_pairs() {
  ANY_ADDRESS=$(any_address "${1}")
  SOURCE_RULES=$(count_rules "${1}" "${ANY_ADDRESS}")
  DESTINATION_RULES=$(count_rules "${ANY_ADDRESS}" "${1}")
  [ "${SOURCE_RULES} ${DESTINATION_RULES}" = "${2} ${2}" ] || fail "${1} has ${SOURCE_RULES} source and ${DESTINATION_RULES} destination rules, expected ${2} and ${2}"
}

assert_one_rule_pair() {
  assert_rule_pairs "${1}" 1
}

require_one_rule_pair() {
  RULE_PROBLEM=$(assert_one_rule_pair "${1}") || fail_arrangement "${RULE_PROBLEM}"
}

assert_two_records_with_eight_fields() {
  FIELD_COUNTS=$(tail -n +2 "${PUBLISHED_USAGE}" | awk -F, '{ print NF }' | tr '\n' ' ')
  [ "${FIELD_COUNTS}" = "8 8 " ] || fail "field counts of the records are '${FIELD_COUNTS}', expected '8 8 '"
}

assert_user_name() {
  USER_NAME=$(grep -F ",${1}," "${PUBLISHED_USAGE}" | cut -d, -f4)
  [ "${USER_NAME}" = "${2}" ] || fail "user name of ${1} is '${USER_NAME}', expected '${2}'"
}

check_environment() {
  [ "$(command -v ip6tables)" = "${TEST_DIRECTORY}/stubs/ip6tables" ] || fail_arrangement "the ip6tables stub is not in use"
  ip link show "${IPV6_INTERFACE}" > /dev/null 2>&1 || fail_arrangement "interface ${IPV6_INTERFACE} does not exist"
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  remove_ipv6_device "${DEVICE_IPV6}"
  [ "$(nvram get lan_ifname)" = "eth0" ] || fail_arrangement "the nvram stub is not in use"
  bc -version > /dev/null 2>&1 || fail_arrangement "GNU bc is not installed"
  add_departed_device "${DEVICE_IP}" "${DEVICE_MAC}"
  add_unanswered_address "${OTHER_IP}"
}

run_scenario() {
  reset_environment
  if REASON=$("${2}"); then
    PASSED=$((PASSED + 1))
    echo "PASS ${1}"
  else
    FAILED=$((FAILED + 1))
    echo "FAIL ${1}: ${REASON}"
  fi
}

prepare_environment() {
  mkdir -p /opt/share/www/bwmon /opt/var/log
  ip link add "${IPV6_INTERFACE}" type veth peer name "${IPV6_INTERFACE}peer" 2> /dev/null
  ip link set "${IPV6_INTERFACE}peer" up
  ip link set "${IPV6_INTERFACE}" up
  reset_environment
  ENVIRONMENT_PROBLEM=$(check_environment)
  ENVIRONMENT_STATUS=${?}
  cat /proc/net/arp
  if [ "${ENVIRONMENT_STATUS}" -ne 0 ]; then
    echo "${ENVIRONMENT_PROBLEM}"
    exit 1
  fi
}

print_summary() {
  echo "Summary: ${PASSED} passed, ${FAILED} failed"
  [ "${FAILED}" -eq 0 ]
}
