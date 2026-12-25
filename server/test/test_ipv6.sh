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
# Tests of server/bwmon.sh with IPv6 addresses, run them with run.sh

# shellcheck source=server/test/helpers.sh
. "$(dirname "${0}")/helpers.sh"

IPV6_RULE_LIMIT=200

use_ipv6_interface() {
  export NVRAM_LAN1_IFNAME="${IPV6_INTERFACE}"
}

add_ipv6_rules_to_the_limit() {
  RULE_INDEX=1
  while [ "${RULE_INDEX}" -le "${IPV6_RULE_LIMIT}" ]
  do
    ip6tables -A RRDIPT -s "2001:db8:1::${RULE_INDEX}" -c 10 1000 -j RETURN
    RULE_INDEX=$((RULE_INDEX + 1))
  done
  ACTUAL_RULES=$(ip6tables -nL RRDIPT | grep -c "2001:db8:1::")
  [ "${ACTUAL_RULES}" -eq "${IPV6_RULE_LIMIT}" ] || fail_arrangement "ip6tables has ${ACTUAL_RULES} rules to the limit, expected ${IPV6_RULE_LIMIT}"
}

connected_ipv6_device_traffic_is_saved() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  set_traffic "${DEVICE_IPV6}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IPV6}" "${DEVICE_MAC}" 5 3
  assert_no_warning
}

setup_adds_one_rule_pair_for_ipv6_address() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  # Act
  run_bwmon setup
  # Assert
  assert_one_rule_pair "${DEVICE_IPV6}"
  assert_seen_mac "${DEVICE_IPV6}" "${DEVICE_MAC}"
}

setup_ignores_link_local_address() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${LINK_LOCAL_IPV6}" "${DEVICE_MAC}"
  # Act
  run_bwmon setup
  # Assert
  assert_rule_pairs "${LINK_LOCAL_IPV6}" 0
  ! grep -q "^${LINK_LOCAL_IPV6} " "${SEEN_HOSTS}" 2> /dev/null || fail "hosts.seen has the link-local address"
}

ipv6_traffic_is_added_to_ipv4_record() {
  # Arrange
  use_ipv6_interface
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  set_traffic "${DEVICE_IP}" 5000 3000
  set_traffic "${DEVICE_IPV6}" 2000 1000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 7 4
  [ "$(wc -l < "${USAGE_RECORDS}")" -eq 1 ] || fail "bwmonUsage.db has '$(cat "${USAGE_RECORDS}")', expected one record"
}

ipv6_traffic_keeps_ipv4_address_of_record() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  add_usage_record "${DEVICE_IP}" "${DEVICE_MAC}" 100 50
  set_traffic "${DEVICE_IPV6}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 105 53
}

ipv4_traffic_replaces_ipv6_address_of_record() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  add_usage_record "${DEVICE_IPV6}" "${DEVICE_MAC}" 100 50
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 105 53
}

removed_seen_ipv6_device_traffic_is_saved() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  remove_ipv6_device "${DEVICE_IPV6}"
  set_traffic "${DEVICE_IPV6}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IPV6}" "${DEVICE_MAC}" 5 3
}

unknown_ipv6_device_traffic_gives_warning() {
  # Arrange
  set_traffic "${DEVICE_IPV6}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  [ ! -s "${USAGE_RECORDS}" ] || fail "unexpected record '$(cat "${USAGE_RECORDS}")'"
  grep -q "WARNING : No MAC for ${DEVICE_IPV6}," "${LOG_FILE}" || fail "no WARNING for ${DEVICE_IPV6} in the log"
}

similar_ipv6_address_does_not_get_traffic() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  connect_ipv6_device "${OTHER_IPV6}" "${OTHER_MAC}"
  setup_bwmon
  set_traffic "${DEVICE_IPV6}" 5000 3000
  set_traffic "${OTHER_IPV6}" 9000 7000
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IPV6}" "${DEVICE_MAC}" 5 3
  assert_usage "${OTHER_IPV6}" "${OTHER_MAC}" 9 7
}

old_format_traffic_is_saved() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  export IP6TABLES_OLD_FORMAT=1
  setup_bwmon
  setup_bwmon
  unset IP6TABLES_OLD_FORMAT
  require_one_rule_pair "${DEVICE_IPV6}"
  set_traffic "${DEVICE_IPV6}" 5000 3000
  export IP6TABLES_OLD_FORMAT=1
  # Act
  run_bwmon update
  # Assert
  assert_usage "${DEVICE_IPV6}" "${DEVICE_MAC}" 5 3
  assert_no_warning
}

router_without_ip6tables_saves_ipv4_traffic() {
  # Arrange
  use_ipv6_interface
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  connect_ipv6_device "${OTHER_IPV6}" "${OTHER_MAC}"
  export IP6TABLES_ABSENT=1
  setup_bwmon
  set_traffic "${DEVICE_IP}" 5000 3000
  # Act
  run_bwmon update
  EXIT_CODE=${?}
  # Assert
  [ "${EXIT_CODE}" -eq 0 ] || fail "update gives exit code ${EXIT_CODE}"
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
  ! grep -q "^${OTHER_IPV6} " "${SEEN_HOSTS}" || fail "hosts.seen has the IPv6 address"
}

published_usage_has_ipv6_address() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  set_traffic "${DEVICE_IPV6}" 5000 3000
  # Act
  run_bwmon update
  # Assert
  PUBLISHED_RECORD=$(tail -n +2 "${PUBLISHED_USAGE}" | cut -d, -f1-6)
  EXPECTED_RECORD="$(date +'%Y-%m'),${DEVICE_IPV6},${DEVICE_MAC},Laptop,5,3"
  [ "${PUBLISHED_RECORD}" = "${EXPECTED_RECORD}" ] || fail "published record is '${PUBLISHED_RECORD}', expected '${EXPECTED_RECORD}'"
}

unused_rules_of_removed_ipv6_device_are_removed() {
  # Arrange
  use_ipv6_interface
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  connect_ipv6_device "${OTHER_IPV6}" "${OTHER_MAC}"
  setup_bwmon
  remove_device "${DEVICE_IP}"
  remove_ipv6_device "${DEVICE_IPV6}"
  require_one_rule_pair "${DEVICE_IPV6}"
  require_seen_mac "${DEVICE_IPV6}" "${DEVICE_MAC}"
  add_ipv6_rules_to_the_limit

  # Act
  run_bwmon update

  # Assert
  assert_rule_pairs "${DEVICE_IPV6}" 0
  assert_seen_mac "${DEVICE_IPV6}" "${DEVICE_MAC}"
  assert_one_rule_pair "${OTHER_IPV6}"
  assert_seen_mac "${OTHER_IPV6}" "${OTHER_MAC}"
  assert_one_rule_pair "${DEVICE_IP}"
  assert_seen_mac "${DEVICE_IP}" "${DEVICE_MAC}"
}

rules_with_traffic_of_removed_ipv6_device_stay() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  remove_ipv6_device "${DEVICE_IPV6}"
  set_traffic "${DEVICE_IPV6}" 0 500
  add_ipv6_rules_to_the_limit

  # Act
  run_bwmon update

  # Assert
  assert_one_rule_pair "${DEVICE_IPV6}"
  assert_seen_mac "${DEVICE_IPV6}" "${DEVICE_MAC}"
}

old_format_unused_rules_are_removed() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  remove_ipv6_device "${DEVICE_IPV6}"
  require_one_rule_pair "${DEVICE_IPV6}"
  add_ipv6_rules_to_the_limit
  export IP6TABLES_OLD_FORMAT=1

  # Act
  run_bwmon update

  # Assert
  unset IP6TABLES_OLD_FORMAT
  assert_rule_pairs "${DEVICE_IPV6}" 0
}

unused_rules_stay_when_rule_count_is_not_above_limit() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  remove_ipv6_device "${DEVICE_IPV6}"
  require_one_rule_pair "${DEVICE_IPV6}"

  # Act
  run_bwmon update

  # Assert
  assert_one_rule_pair "${DEVICE_IPV6}"
  assert_seen_mac "${DEVICE_IPV6}" "${DEVICE_MAC}"
}

setup_adds_absent_ipv6_upload_rule() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  ip6tables -D RRDIPT -s "${DEVICE_IPV6}" -j RETURN || fail_arrangement "the upload rule of ${DEVICE_IPV6} is not deleted"
  # Act
  run_bwmon setup
  # Assert
  assert_one_rule_pair "${DEVICE_IPV6}"
}

setup_forgets_ipv6_address_without_rules_and_neighbor() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  echo "${DEVICE_IPV6} ${DEVICE_MAC}" > "${SEEN_HOSTS}"
  # Act
  run_bwmon setup
  # Assert
  ! grep -q "^${DEVICE_IPV6} " "${SEEN_HOSTS}" || fail "hosts.seen has the IPv6 address without rules"
  assert_seen_mac "${DEVICE_IP}" "${DEVICE_MAC}"
}

setup_keeps_removed_ipv6_address_with_rules() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  remove_ipv6_device "${DEVICE_IPV6}"
  export IP6TABLES_OLD_FORMAT=1
  # Act
  run_bwmon setup
  # Assert
  unset IP6TABLES_OLD_FORMAT
  assert_one_rule_pair "${DEVICE_IPV6}"
  assert_seen_mac "${DEVICE_IPV6}" "${DEVICE_MAC}"
}

setup_keeps_removed_ipv6_address_when_rule_listing_fails() {
  # Arrange
  use_ipv6_interface
  connect_ipv6_device "${DEVICE_IPV6}" "${DEVICE_MAC}"
  setup_bwmon
  remove_ipv6_device "${DEVICE_IPV6}"
  export IP6TABLES_LISTING_FAILS=1
  # Act
  run_bwmon setup
  # Assert
  unset IP6TABLES_LISTING_FAILS
  assert_seen_mac "${DEVICE_IPV6}" "${DEVICE_MAC}"
}

prepare_environment

run_scenario 24 "traffic of a connected IPv6 device is saved" connected_ipv6_device_traffic_is_saved
run_scenario 25 "setup adds one rule pair for an IPv6 address" setup_adds_one_rule_pair_for_ipv6_address
run_scenario 26 "setup ignores a link-local IPv6 address" setup_ignores_link_local_address
run_scenario 27 "IPv6 traffic is added to the IPv4 record of the same MAC" ipv6_traffic_is_added_to_ipv4_record
run_scenario 28 "IPv6 traffic keeps the IPv4 address of the record" ipv6_traffic_keeps_ipv4_address_of_record
run_scenario 29 "IPv4 traffic replaces the IPv6 address of the record" ipv4_traffic_replaces_ipv6_address_of_record
run_scenario 30 "traffic of a removed IPv6 device that setup saw is saved" removed_seen_ipv6_device_traffic_is_saved
run_scenario 31 "traffic of an unknown IPv6 device gives a WARNING" unknown_ipv6_device_traffic_gives_warning
run_scenario 32 "similar IPv6 address does not get the traffic" similar_ipv6_address_does_not_get_traffic
run_scenario 33 "IPv6 traffic is saved with the output format of ip6tables 1.4.15 (empty opt column, /128)" old_format_traffic_is_saved
run_scenario 34 "router without ip6tables saves the IPv4 traffic" router_without_ip6tables_saves_ipv4_traffic
run_scenario 35 "usage.db has the IPv6 address of an IPv6-only device" published_usage_has_ipv6_address

run_scenario 36 "above the rule limit, unused rules of a removed IPv6 device are removed, other rules stay" unused_rules_of_removed_ipv6_device_are_removed
run_scenario 37 "above the rule limit, rules of a removed IPv6 device with traffic stay" rules_with_traffic_of_removed_ipv6_device_stay
run_scenario 38 "above the rule limit, unused IPv6 rules are removed with the output format of ip6tables 1.4.15" old_format_unused_rules_are_removed
run_scenario 39 "unused IPv6 rules stay when the rule count is not above the limit" unused_rules_stay_when_rule_count_is_not_above_limit

run_scenario 41 "setup adds the IPv6 upload rule when only the download rule exists" setup_adds_absent_ipv6_upload_rule
run_scenario 42 "setup removes the hosts.seen line of an IPv6 address with no rule and no neighbor entry" setup_forgets_ipv6_address_without_rules_and_neighbor
run_scenario 43 "setup keeps the hosts.seen line of a removed IPv6 address that has rules" setup_keeps_removed_ipv6_address_with_rules
run_scenario 44 "setup keeps the hosts.seen line of a removed IPv6 address when the rule listing fails" setup_keeps_removed_ipv6_address_when_rule_listing_fails
print_summary
