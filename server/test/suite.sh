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
# Runs in the test container: all server script tests, then the line coverage of server/bwmon.sh

TEST_DIRECTORY=$(cd "$(dirname "${0}")" && pwd) || exit 1

STATUS=0
sh "${TEST_DIRECTORY}/test_ipv4.sh" || STATUS=1
sh "${TEST_DIRECTORY}/test_ipv6.sh" || STATUS=1
sh "${TEST_DIRECTORY}/test_common.sh" || STATUS=1

# The trace output mixes with stderr, thus the results of the traced run are not used
export TRACE_FILE=/tmp/bwmon_trace
rm -f "${TRACE_FILE}".*
sh "${TEST_DIRECTORY}/test_ipv4.sh" > /dev/null 2>&1
sh "${TEST_DIRECTORY}/test_ipv6.sh" > /dev/null 2>&1
sh "${TEST_DIRECTORY}/test_common.sh" > /dev/null 2>&1

REPOSITORY=$(cd "${TEST_DIRECTORY}/../.." && pwd) || exit 1
[ -z "${REPORT_DIRECTORY}" ] || rm -f "${REPORT_DIRECTORY}/lcov.info" "${REPORT_DIRECTORY}/summary.txt"
sh "${TEST_DIRECTORY}/coverage.sh" "${REPOSITORY}" server/bwmon.sh "${TRACE_FILE}.bwmon.sh" || STATUS=1
exit "${STATUS}"
