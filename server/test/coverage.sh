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
# Line coverage of a shell script from the line numbers of its trace output
# Usage: coverage.sh repository script_path trace_file [minimum_percent]
# script_path is relative to the repository; REPORT_DIRECTORY gets lcov.info and summary.txt

SCRIPT_PATH=${2}
SCRIPT=${1}/${SCRIPT_PATH}
TRACE_FILE=${3}
MINIMUM_PERCENT=${4:-100}
EXECUTABLE_LINES=/tmp/coverage_executable_$$.tmp
LINE_HITS=/tmp/coverage_hits_$$.tmp
TRACE_COUNTS=/tmp/coverage_counts_$$.tmp
SUMMARY=/tmp/coverage_summary_$$.tmp

# The trace has no entry for comments, block keywords, function headers, for lines and case patterns
awk '
  /^[[:space:]]*$/ { next }
  /^[[:space:]]*#/ { next }
  /^[[:space:]]*(\{|\}|do|done|then|else|fi|esac|;;)([[:space:]].*)?$/ { next }
  /^[a-z_0-9]+\(\) \{$/ { next }
  /^[[:space:]]*case .* in$/ { next }
  /^[[:space:]]*for .* in .*$/ { next }
  /^[[:space:]]*[^()]+\)$/ { next }
  { print NR }
' "${SCRIPT}" > "${EXECUTABLE_LINES}"

# One "line hits" row for each executable line
sort -n "${TRACE_FILE}" 2> /dev/null | uniq -c > "${TRACE_COUNTS}"
awk -v counts="${TRACE_COUNTS}" 'FILENAME == counts { hits[$2] = $1; next } { print $1, hits[$1] + 0 }' \
  "${TRACE_COUNTS}" "${EXECUTABLE_LINES}" > "${LINE_HITS}"

TOTAL=$(wc -l < "${LINE_HITS}")
MISSED=$(awk '$2 == 0 { count++ } END { print count + 0 }' "${LINE_HITS}")
PERCENT=$(( (TOTAL - MISSED) * 100 / TOTAL ))

{
  echo "Coverage of ${SCRIPT_PATH}: $((TOTAL - MISSED)) of ${TOTAL} lines (${PERCENT}%), minimum ${MINIMUM_PERCENT}%"
  awk '$2 == 0 { print $1 }' "${LINE_HITS}" | while read -r LINE_NUMBER
  do
    echo "  not covered ${LINE_NUMBER}: $(sed -n "${LINE_NUMBER}p" "${SCRIPT}")"
  done
} > "${SUMMARY}"
cat "${SUMMARY}"

if [ -n "${REPORT_DIRECTORY}" ]; then
  cat "${SUMMARY}" >> "${REPORT_DIRECTORY}/summary.txt"
  {
    echo "TN:"
    echo "SF:${SCRIPT_PATH}"
    awk '{ print "DA:" $1 "," $2 }' "${LINE_HITS}"
    echo "LF:${TOTAL}"
    echo "LH:$((TOTAL - MISSED))"
    echo "end_of_record"
  } >> "${REPORT_DIRECTORY}/lcov.info"
fi

rm -f "${EXECUTABLE_LINES}" "${TRACE_COUNTS}" "${LINE_HITS}" "${SUMMARY}"
[ "${PERCENT}" -ge "${MINIMUM_PERCENT}" ]
