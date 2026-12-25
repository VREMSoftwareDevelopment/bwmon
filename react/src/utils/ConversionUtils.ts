/*
 *      Copyright (C) 2010 - 2026 VREM Software Development <VREMSoftwareDevelopment@gmail.com>
 *
 *      Licensed under the Apache License, Version 2.0 (the "License");
 *      you may not use this file except in compliance with the License.
 *      You may obtain a copy of the License at
 *
 *           http: //www.apache.org/licenses/LICENSE-2.0
 *
 *      Unless required by applicable law or agreed to in writing, software
 *      distributed under the License is distributed on an "AS IS" BASIS,
 *      WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 *      See the License for the specific language governing permissions and
 *      limitations under the License.
 *
 * Bandwidth Monitor
 */

import { DateTime } from 'luxon';

export const timeToDate = (time: string | number | bigint): string =>
    DateTime.fromSeconds(Number(time)).toFormat('MMM dd, yyyy HH:mm');
export const toMonth = (month: string | number | bigint): string => DateTime.local(2012, Number(month)).toFormat('MMMM');
export const usageInGBytes = (value: string | number | bigint): string => (Number(value) / 1000000).toFixed(3);
export const toGBytes = (value: number): number => value / 1000000;
export const toPercent = (value: string | number | bigint): string => Number(value).toFixed(1) + '%';
export const toPercentage = (value: number, total: number): number => (total === 0 ? 0 : +((value * 100) / total).toFixed(1));
export const toIPv4 = (value: string | number): string => {
    const v = Number(value);
    return (v >>> 24) + '.' + ((v >> 16) & 255) + '.' + ((v >> 8) & 255) + '.' + (v & 255);
};
export const fromIPv4 = (value: string): number =>
    value.split('.').reduce((value, octet) => (value << 8) + parseInt(octet, 10), 0) >>> 0;
const IPV4_MAXIMUM = 0xffffffffn;
const IPV6_GROUPS = 8;
const hasText = (group: string): boolean => group !== '';
export const fromIPv6 = (value: string): bigint => {
    const missingGroups = Math.max(0, IPV6_GROUPS - value.split(':').filter(hasText).length);
    return value
        .replace('::', ':' + '0:'.repeat(missingGroups))
        .split(':')
        .filter(hasText)
        .reduce((result, group) => (result << 16n) + BigInt(Number.parseInt(group, 16) || 0), 0n);
};
export const toIPv6 = (value: bigint): string => {
    const groups = Array.from({ length: IPV6_GROUPS }, (_, index) => (value >> BigInt(16 * (IPV6_GROUPS - 1 - index))) & 0xffffn);
    const text = groups.map((group) => group.toString(16)).join(':');
    const longestZeroRun = [...text.matchAll(/\b0(?::0)+\b/g)].reduce(
        (longest, run) => (run[0].length > longest.length ? { index: run.index, length: run[0].length } : longest),
        { index: 0, length: 0 }
    );
    const compressed = text.slice(0, longestZeroRun.index) + text.slice(longestZeroRun.index + longestZeroRun.length);
    return compressed.replace(/^:|:$|^$/, '::');
};
export const fromIP = (value: string): bigint => (value.includes(':') ? fromIPv6(value) : BigInt(fromIPv4(value)));
export const toIP = (value: string | number | bigint): string => {
    const address = BigInt(value);
    return address > IPV4_MAXIMUM ? toIPv6(address) : toIPv4(Number(address));
};
export const toErrorMessage = (err: unknown): string => (err instanceof Error ? err.message : String(err));
