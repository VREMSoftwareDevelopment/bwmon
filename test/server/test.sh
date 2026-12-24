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
# Tests of server/bwmon.sh, run them with run.sh

TEST_DIRECTORY=$(cd "$(dirname "${0}")" && pwd) || exit 1
BWMON="${TEST_DIRECTORY}/../../server/bwmon.sh"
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
ZERO_MAC=00:00:00:00:00:00
CREATE_TIME=1700000000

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

reset_environment() {
  iptables -N RRDIPT 2> /dev/null
  iptables -F RRDIPT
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

set_rule_counter() {
  RULE_NUMBER=$(iptables -nL RRDIPT --line-numbers | awk -v source="${1}" -v destination="${2}" '$5 == source && $6 == destination { print $1 }')
  if [ -n "${RULE_NUMBER}" ]; then
    iptables -R RRDIPT "${RULE_NUMBER}" -s "${1}" -d "${2}" -c 10 "${3}" -j RETURN
  else
    iptables -I RRDIPT -s "${1}" -d "${2}" -c 10 "${3}" -j RETURN
  fi
  ACTUAL_BYTES=$(iptables -L RRDIPT -vnx | awk -v source="${1}" -v destination="${2}" '$8 == source && $9 == destination { print $2 }')
  [ "${ACTUAL_BYTES}" = "${3}" ] || fail_arrangement "counter from ${1} to ${2} is '${ACTUAL_BYTES}', expected '${3}'"
}

set_traffic() {
  set_rule_counter 0.0.0.0/0 "${1}" "${2}"
  set_rule_counter "${1}" 0.0.0.0/0 "${3}"
}

list_rule_bytes() {
  iptables -L RRDIPT -vnx | awk -v source="${1}" -v destination="${2}" '$8 == source && $9 == destination { print $2 }' | tr '\n' ' '
}

add_second_rule_pair() {
  FIRST_DOWNLOAD=$(list_rule_bytes 0.0.0.0/0 "${1}")
  FIRST_UPLOAD=$(list_rule_bytes "${1}" 0.0.0.0/0)
  iptables -A RRDIPT -s "${1}" -c 10 "${3}" -j RETURN
  iptables -A RRDIPT -d "${1}" -c 10 "${2}" -j RETURN
  require_two_rule_pairs "${1}"
  DOWNLOAD_BYTES=$(list_rule_bytes 0.0.0.0/0 "${1}")
  UPLOAD_BYTES=$(list_rule_bytes "${1}" 0.0.0.0/0)
  [ "${DOWNLOAD_BYTES}" = "${FIRST_DOWNLOAD}${2} " ] || fail_arrangement "download counters of ${1} are '${DOWNLOAD_BYTES}', expected '${FIRST_DOWNLOAD}${2} '"
  [ "${UPLOAD_BYTES}" = "${FIRST_UPLOAD}${3} " ] || fail_arrangement "upload counters of ${1} are '${UPLOAD_BYTES}', expected '${FIRST_UPLOAD}${3} '"
}

add_user_name() {
  echo "${1} ${2}" >> "${USER_NAMES}"
}

add_usage_record() {
  echo "$(date +'%Y-%m'),${2},${1},${3},${4},${CREATE_TIME},${CREATE_TIME}" >> "${USAGE_RECORDS}"
}

run_bwmon() {
  sh "${BWMON}" "${1}" "${DATA_DIRECTORY}" > "${STANDARD_OUTPUT}" 2> "${STANDARD_ERROR}"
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
  [ "${SEEN_LINES}" = "${1} ${2}" ] || fail "hosts.seen has '${SEEN_LINES}' for ${1}, expected '${1} ${2}'"
}

require_seen_mac() {
  SEEN_PROBLEM=$(assert_seen_mac "${1}" "${2}") || fail_arrangement "${SEEN_PROBLEM}"
}

count_rules() {
  iptables -nL RRDIPT | awk -v source="${1}" -v destination="${2}" '$4 == source && $5 == destination { count++ } END { print count + 0 }'
}

assert_rule_pairs() {
  SOURCE_RULES=$(count_rules "${1}" 0.0.0.0/0)
  DESTINATION_RULES=$(count_rules 0.0.0.0/0 "${1}")
  [ "${SOURCE_RULES} ${DESTINATION_RULES}" = "${2} ${2}" ] || fail "${1} has ${SOURCE_RULES} source and ${DESTINATION_RULES} destination rules, expected ${2} and ${2}"
}

assert_one_rule_pair() {
  assert_rule_pairs "${1}" 1
}

require_one_rule_pair() {
  RULE_PROBLEM=$(assert_one_rule_pair "${1}") || fail_arrangement "${RULE_PROBLEM}"
}

require_two_rule_pairs() {
  RULE_PROBLEM=$(assert_rule_pairs "${1}" 2) || fail_arrangement "${RULE_PROBLEM}"
}

assert_two_records_with_eight_fields() {
  FIELD_COUNTS=$(tail -n +2 "${PUBLISHED_USAGE}" | awk -F, '{ print NF }' | tr '\n' ' ')
  [ "${FIELD_COUNTS}" = "8 8 " ] || fail "field counts of the records are '${FIELD_COUNTS}', expected '8 8 '"
}

assert_user_name() {
  USER_NAME=$(grep -F ",${1}," "${PUBLISHED_USAGE}" | cut -d, -f4)
  [ "${USER_NAME}" = "${2}" ] || fail "user name of ${1} is '${USER_NAME}', expected '${2}'"
}

connected_device_traffic_is_saved() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
}

removed_seen_device_traffic_is_saved() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  remove_device "${DEVICE_IP}"
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
}

unknown_device_traffic_gives_warning() {
  # Arrange
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  [ ! -s "${USAGE_RECORDS}" ] || fail "unexpected record '$(cat "${USAGE_RECORDS}")'"
  grep -q "WARNING" "${LOG_FILE}" || fail "no WARNING in the log"
}

new_traffic_is_added_to_existing_record() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  add_usage_record "${DEVICE_IP}" "${DEVICE_MAC}" 100 50
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 105 53
  [ "$(cut -d, -f6 "${USAGE_RECORDS}")" = "${CREATE_TIME}" ] || fail "the create time of the record changed"
}

unknown_device_without_traffic_is_ignored() {
  # Arrange
  add_usage_record "${OTHER_IP}" "${OTHER_MAC}" 100 50
  RECORDS_BEFORE=$(cat "${USAGE_RECORDS}")
  set_traffic "${DEVICE_IP}" 0 0
  # Act
  run_bwmon update
  # Assert
  [ "$(cat "${USAGE_RECORDS}")" = "${RECORDS_BEFORE}" ] || fail "bwmonUsage.db changed"
  assert_no_warning
}

setup_keeps_newest_mac() {
  # Arrange
  connect_device "${DEVICE_IP}" "${OTHER_MAC}"
  setup_bwmon
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  # Act
  run_bwmon setup
  # Assert
  assert_seen_mac "${DEVICE_IP}" "${DEVICE_MAC}"
}

published_usage_has_header_and_eight_fields() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  add_usage_record "${OTHER_IP}" "${OTHER_MAC}" 100 50
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  [ -f "${PUBLISHED_USAGE}" ] || fail "usage.db does not exist"
  [ "$(head -n 1 "${PUBLISHED_USAGE}")" = "/*Bandwidth Monitor Data*/" ] || fail "usage.db has no header line"
  assert_two_records_with_eight_fields
  EXPECTED_RECORD="$(date +'%Y-%m'),${DEVICE_IP},${DEVICE_MAC},Laptop,5,3,"
  grep -qF "${EXPECTED_RECORD}" "${PUBLISHED_USAGE}" || fail "usage.db has no record '${EXPECTED_RECORD}'"
}

setup_keeps_good_mac_after_zero_mac() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  remove_device "${DEVICE_IP}"
  add_unanswered_address "${DEVICE_IP}"
  # Act
  run_bwmon setup
  # Assert
  assert_seen_mac "${DEVICE_IP}" "${DEVICE_MAC}"
}

seen_hosts_have_no_header_and_no_zero_mac() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  add_unanswered_address "${OTHER_IP}"
  export NVRAM_LAN1_IFNAME=""
  # Act
  run_bwmon setup
  # Assert
  assert_seen_mac "${DEVICE_IP}" "${DEVICE_MAC}"
  ! grep -qF "${ZERO_MAC}" "${SEEN_HOSTS}" || fail "hosts.seen has a zero MAC"
  UNEXPECTED_LINES=$(grep -vE '^[0-9.]+ [0-9A-Fa-f:]{17}$' "${SEEN_HOSTS}")
  [ -z "${UNEXPECTED_LINES}" ] || fail "hosts.seen has the line '${UNEXPECTED_LINES}'"
}

update_works_without_seen_hosts() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  set_traffic "${DEVICE_IP}" 5000 3000
  [ ! -e "${SEEN_HOSTS}" ] || fail_arrangement "hosts.seen exists"
  # Act
  run_bwmon update
  EXIT_CODE=${?}
  # Assert
  [ "${EXIT_CODE}" -eq 0 ] || fail "update gives exit code ${EXIT_CODE}"
  [ ! -s "${STANDARD_ERROR}" ] || fail "update gives the error '$(cat "${STANDARD_ERROR}")'"
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
  assert_no_warning
}

departed_device_traffic_uses_arp_mac() {
  # Arrange
  add_departed_device "${DEVICE_IP}" "${DEVICE_MAC}"
  set_traffic "${DEVICE_IP}" 5000 3000
  [ ! -e "${SEEN_HOSTS}" ] || fail_arrangement "hosts.seen exists"
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
}

similar_address_does_not_get_traffic() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  connect_device "${OTHER_IP}" "${OTHER_MAC}"
  setup_bwmon
  remove_device "${DEVICE_IP}"
  add_usage_record "${OTHER_IP}" "${OTHER_MAC}" 100 50
  OTHER_RECORD=$(cat "${USAGE_RECORDS}")
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  [ "$(grep -F ",${OTHER_MAC}," "${USAGE_RECORDS}")" = "${OTHER_RECORD}" ] || fail "the record of ${OTHER_IP} changed"
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
}

changed_mac_traffic_uses_arp_mac() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  require_seen_mac "${DEVICE_IP}" "${DEVICE_MAC}"
  connect_device "${DEVICE_IP}" "${NEW_MAC}"
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${NEW_MAC}" 5 3
  assert_no_usage "${DEVICE_MAC}"
}

unanswered_address_traffic_uses_seen_mac() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  require_seen_mac "${DEVICE_IP}" "${DEVICE_MAC}"
  remove_device "${DEVICE_IP}"
  add_unanswered_address "${DEVICE_IP}"
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
  assert_no_usage "${ZERO_MAC}"
}

containing_address_does_not_get_traffic() {
  # Arrange
  connect_device "${CONTAINED_IP}" "${DEVICE_MAC}"
  connect_device "${CONTAINING_IP}" "${OTHER_MAC}"
  setup_bwmon
  require_seen_mac "${CONTAINED_IP}" "${DEVICE_MAC}"
  remove_device "${CONTAINED_IP}"
  grep -q "${CONTAINED_IP} " /proc/net/arp || fail_arrangement "no ARP entry contains a match of ${CONTAINED_IP}"
  set_traffic "${CONTAINED_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${CONTAINED_IP}" "${DEVICE_MAC}" 5 3
  assert_no_usage "${OTHER_MAC}"
}

setup_keeps_similar_address() {
  # Arrange
  connect_device "${OTHER_IP}" "${OTHER_MAC}"
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  require_seen_mac "${DEVICE_IP}" "${DEVICE_MAC}"
  remove_device "${OTHER_IP}"
  connect_device "${DEVICE_IP}" "${NEW_MAC}"
  # Act
  run_bwmon setup
  # Assert
  assert_seen_mac "${DEVICE_IP}" "${NEW_MAC}"
  assert_seen_mac "${OTHER_IP}" "${OTHER_MAC}"
}

setup_adds_rules_for_contained_address() {
  # Arrange
  connect_device "${CONTAINING_IP}" "${OTHER_MAC}"
  setup_bwmon
  require_one_rule_pair "${CONTAINING_IP}"
  iptables -nL RRDIPT | grep -q "${CONTAINED_IP} " || fail_arrangement "no rule contains a match of ${CONTAINED_IP}"
  connect_device "${CONTAINED_IP}" "${DEVICE_MAC}"
  # Act
  run_bwmon setup
  # Assert
  assert_one_rule_pair "${CONTAINED_IP}"
  assert_one_rule_pair "${CONTAINING_IP}"
}

containing_address_does_not_give_user_name() {
  # Arrange
  add_user_name "${CONTAINING_IP}" Printer
  add_user_name "${CONTAINING_IP}" Printer.lan
  grep -q "${CONTAINED_IP} " "${USER_NAMES}" || fail_arrangement "no user name line contains a match of ${CONTAINED_IP}"
  add_usage_record "${CONTAINED_IP}" "${DEVICE_MAC}" 5 3
  add_usage_record "${CONTAINING_IP}" "${OTHER_MAC}" 100 50
  # Act
  run_bwmon publish
  # Assert
  assert_user_name "${CONTAINED_IP}" Laptop
  assert_user_name "${CONTAINING_IP}" Printer
  assert_two_records_with_eight_fields
}

duplicate_rules_traffic_is_saved_once() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  connect_device "${OTHER_IP}" "${OTHER_MAC}"
  setup_bwmon
  set_traffic "${DEVICE_IP}" 5000 3000
  add_second_rule_pair "${DEVICE_IP}" 0 0
  set_traffic "${OTHER_IP}" 1600 1700
  add_second_rule_pair "${OTHER_IP}" 2600 1500
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
  assert_usage "${OTHER_IP}" "${OTHER_MAC}" 4 3
}

duplicate_seen_host_lines_give_one_record() {
  # Arrange
  echo "${DEVICE_IP} ${DEVICE_MAC}" > "${SEEN_HOSTS}"
  echo "${DEVICE_IP} ${NEW_MAC}" >> "${SEEN_HOSTS}"
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
  [ "$(wc -l < "${USAGE_RECORDS}")" -eq 1 ] || fail "bwmonUsage.db does not have one line"
}

check_environment() {
  [ "$(nvram get lan_ifname)" = "eth0" ] || fail_arrangement "the nvram stub is not in use"
  bc -version > /dev/null 2>&1 || fail_arrangement "GNU bc is not installed"
  add_departed_device "${DEVICE_IP}" "${DEVICE_MAC}"
  add_unanswered_address "${OTHER_IP}"
}

run_scenario() {
  reset_environment
  if REASON=$("${3}"); then
    PASSED=$((PASSED + 1))
    echo "PASS ${1} ${2}"
  else
    FAILED=$((FAILED + 1))
    echo "FAIL ${1} ${2}: ${REASON}"
  fi
}

mkdir -p /opt/share/www/bwmon /opt/var/log
reset_environment
ENVIRONMENT_PROBLEM=$(check_environment)
ENVIRONMENT_STATUS=${?}
cat /proc/net/arp
if [ "${ENVIRONMENT_STATUS}" -ne 0 ]; then
  echo "${ENVIRONMENT_PROBLEM}"
  exit 1
fi

run_scenario 1 "traffic of a connected device is saved" connected_device_traffic_is_saved
run_scenario 2 "traffic of a removed device that setup saw is saved" removed_seen_device_traffic_is_saved
run_scenario 3 "traffic of an unknown device gives a WARNING" unknown_device_traffic_gives_warning
run_scenario 4 "new traffic is added to the existing record" new_traffic_is_added_to_existing_record
run_scenario 5 "unknown device without traffic is ignored" unknown_device_without_traffic_is_ignored
run_scenario 6 "setup keeps the newest MAC" setup_keeps_newest_mac
run_scenario 7 "usage.db has the header line and 8 fields" published_usage_has_header_and_eight_fields
run_scenario 8 "setup keeps the good MAC after a zero MAC" setup_keeps_good_mac_after_zero_mac
run_scenario 9 "hosts.seen has no header line and no zero MAC" seen_hosts_have_no_header_and_no_zero_mac
run_scenario 10 "update works without hosts.seen" update_works_without_seen_hosts
run_scenario 11 "traffic of a departed device uses the MAC of its ARP entry" departed_device_traffic_uses_arp_mac
run_scenario 12 "similar IP address does not get the traffic" similar_address_does_not_get_traffic
run_scenario 13 "traffic of a device with a changed MAC uses the MAC of its ARP entry" changed_mac_traffic_uses_arp_mac
run_scenario 14 "traffic of an unanswered IP address uses the MAC that setup saw" unanswered_address_traffic_uses_seen_mac
run_scenario 15 "IP address that contains a match of the IP address does not get the traffic" containing_address_does_not_get_traffic
run_scenario 16 "setup keeps the MAC of a similar IP address" setup_keeps_similar_address
run_scenario 17 "setup adds rules for an IP address when another IP address contains a match of it" setup_adds_rules_for_contained_address
run_scenario 18 "IP address does not get the user name of an IP address that contains a match of it" containing_address_does_not_give_user_name
run_scenario 19 "traffic of duplicate rules is added together and saved once" duplicate_rules_traffic_is_saved_once
run_scenario 20 "two hosts.seen lines for one IP address give one record with the first MAC" duplicate_seen_host_lines_give_one_record

echo "Summary: ${PASSED} passed, ${FAILED} failed"
[ "${FAILED}" -eq 0 ]
