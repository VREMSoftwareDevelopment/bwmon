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
# Tests of server/bwmon.sh that do not depend on the IP version, run them with run.sh

# shellcheck source=server/test/helpers.sh
. "$(dirname "${0}")/helpers.sh"

unknown_command_shows_usage() {
  # Act
  run_bwmon unknown
  EXIT_CODE=${?}
  # Assert
  [ "${EXIT_CODE}" -eq 1 ] || fail "exit code is ${EXIT_CODE}, expected 1"
  grep -q "^Usage : .* {setup|update|publish} path$" "${STANDARD_OUTPUT}" || fail "no usage message in the output"
  [ ! -s "${USAGE_RECORDS}" ] || fail "unexpected record '$(cat "${USAGE_RECORDS}")'"
}

stale_lock_file_is_removed() {
  # Arrange
  connect_device "${DEVICE_IP}" "${DEVICE_MAC}"
  setup_bwmon
  set_traffic "${DEVICE_IP}" 5000 3000
  echo "${ABSENT_PROCESS}" > /tmp/bwmon.lock
  [ ! -d "/proc/${ABSENT_PROCESS}" ] || fail_arrangement "process ${ABSENT_PROCESS} exists"
  # Act
  run_bwmon update
  # Assert
  grep -q "WARNING : Lockfile detected but process ${ABSENT_PROCESS} does not exist" "${LOG_FILE}" || fail "no WARNING about the lock file in the log"
  assert_usage "${DEVICE_IP}" "${DEVICE_MAC}" 5 3
  [ ! -f /tmp/bwmon.lock ] || fail "the lock file is not removed"
}

setup_disables_enabled_flow_cache() {
  # Arrange
  enable_flow_cache
  # Act
  run_bwmon setup
  # Assert
  assert_flow_cache_is_disabled
}

setup_disables_enabled_unicast_flow_cache() {
  # Arrange
  export FLOW_CACHE_UNICAST_LABEL="Ucast "
  enable_flow_cache
  # Act
  run_bwmon setup
  # Assert
  assert_flow_cache_is_disabled
}

setup_ignores_disabled_flow_cache() {
  # Arrange
  fc disable
  # Act
  run_bwmon setup
  # Assert
  ! grep -q "Flow Cache" "${LOG_FILE}" || fail "unexpected message about the Flow Cache in the log"
}

prepare_environment

run_scenario "unknown command shows the usage message" unknown_command_shows_usage
run_scenario "stale lock file is removed and the update continues" stale_lock_file_is_removed
run_scenario "setup disables an enabled Flow Cache" setup_disables_enabled_flow_cache
run_scenario "setup disables an enabled Flow Cache that has a unicast status line" setup_disables_enabled_unicast_flow_cache
run_scenario "setup ignores a disabled Flow Cache" setup_ignores_disabled_flow_cache

print_summary
