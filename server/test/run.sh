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
# Builds the test image and runs the server script tests in a container; the coverage reports go to reports/coverage

IMAGE="bwmon-server-tests"
TEST_DIRECTORY=$(cd "$(dirname "${0}")" && pwd) || exit 1
REPOSITORY=$(cd "${TEST_DIRECTORY}/../.." && pwd) || exit 1

REPORTS="${TEST_DIRECTORY}/reports/coverage"

mkdir -p "${REPORTS}" || exit 1
docker build --quiet --tag "${IMAGE}" "${TEST_DIRECTORY}" || exit 1
docker run --rm --cap-add=NET_ADMIN \
  --volume "${REPOSITORY}:/repository:ro" \
  --volume "${REPORTS}:/reports" \
  --env REPORT_DIRECTORY=/reports \
  "${IMAGE}" sh /repository/server/test/suite.sh
