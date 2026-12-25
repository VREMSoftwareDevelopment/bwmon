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

import { fromIP } from '@utils';
import usage from '@services/Usage';
import Data from '@services/Data';
import API from './API';

vi.mock('@services/Usage');

describe('API', () => {
    it('should return years', async () => {
        const expected = [2013, 2012, 2011];
        const actual = await API.getYears();
        expect(JSON.stringify(actual)).toEqual(JSON.stringify(expected));
    });

    it('should return months', async () => {
        const expected = [
            'November',
            'October',
            'September',
            'August',
            'July',
            'June',
            'May',
            'April',
            'March',
            'February',
            'January',
        ];
        const actual = await API.getMonths(2013);
        expect(JSON.stringify(actual)).toEqual(JSON.stringify(expected));
    });

    it('should return data by year', async () => {
        const expected = [
            { id: 2013, download: 603928097, upload: 35772955, total: 639701052, average: 1752605.622, days: 365 },
            { id: 2012, download: 413484937, upload: 23242362, total: 436727299, average: 1193243.986, days: 366 },
            { id: 2011, download: 139938627, upload: 10744984, total: 150683611, average: 412831.811, days: 365 },
        ];
        const actual = await API.getUsageByYear();
        expect(JSON.stringify(actual)).toEqual(JSON.stringify(expected));
    });

    it('should return usage data by month', async () => {
        const expected = [
            {
                id: 12,
                download: 21926209,
                upload: 1936607,
                total: 23862816,
                average: 769768.258,
                days: 31,
                percent: 15.8,
            },
            { id: 11, download: 10920971, upload: 693868, total: 11614839, average: 387161.3, days: 30, percent: 7.7 },
            { id: 10, download: 13960244, upload: 1577944, total: 15538188, average: 501231.871, days: 31, percent: 10.3 },
            { id: 9, download: 14874630, upload: 1162039, total: 16036669, average: 534555.633, days: 30, percent: 10.6 },
            {
                id: 8,
                download: 29506551,
                upload: 1782830,
                total: 31289381,
                average: 1009334.871,
                days: 31,
                percent: 20.8,
            },
            { id: 7, download: 21800593, upload: 1506038, total: 23306631, average: 751826.806, days: 31, percent: 15.5 },
            { id: 6, download: 26949429, upload: 2085658, total: 29035087, average: 967836.233, days: 30, percent: 19.3 },
        ];
        const actual = await API.getUsageByMonth(2011);
        expect(JSON.stringify(actual.usage)).toEqual(JSON.stringify(expected));
    });

    it('should return total by month', async () => {
        const expected = {
            id: 2011,
            download: 139938627,
            upload: 10744984,
            total: 150683611,
            average: 412831.811,
            days: 365,
        };
        const actual = await API.getUsageByMonth(2011);
        expect(JSON.stringify(actual.total)).toEqual(JSON.stringify(expected));
    });

    it('should return usage data by user', async () => {
        const expected = [
            {
                id: 37,
                IP: fromIP('192.168.1.10'),
                MAC: '00:1C:25:27:9B:AE',
                user: 'COMPUTER-3',
                download: 7241231,
                upload: 410184,
                firstSeen: 1320188401,
                lastSeen: 1322703002,
                year: 2011,
                month: 11,
                total: 7651415,
                days: 30,
                average: 255047.167,
                percent: 65.9,
            },
            {
                id: 36,
                IP: fromIP('192.168.1.12'),
                MAC: '00:26:9E:C4:A0:40',
                user: 'COMPUTER-5',
                download: 2734650,
                upload: 246716,
                firstSeen: 1320184802,
                lastSeen: 1322701201,
                year: 2011,
                month: 11,
                total: 2981366,
                days: 30,
                average: 99378.867,
                percent: 25.7,
            },
            {
                id: 33,
                IP: fromIP('192.168.1.14'),
                MAC: '00:24:8D:28:F2:9A',
                user: 'COMPUTER-1',
                download: 232214,
                upload: 6366,
                firstSeen: 1320519602,
                lastSeen: 1322361007,
                year: 2011,
                month: 11,
                total: 238580,
                days: 22,
                average: 10844.545,
                percent: 2.1,
            },
            {
                id: 35,
                IP: fromIP('192.168.1.15'),
                MAC: '00:1A:A0:C7:19:08',
                user: 'COMPUTER-9',
                download: 655493,
                upload: 22010,
                firstSeen: 1321403402,
                lastSeen: 1322701201,
                year: 2011,
                month: 11,
                total: 677503,
                days: 16,
                average: 42343.938,
                percent: 5.8,
            },
            {
                id: 38,
                IP: fromIP('192.168.1.21'),
                MAC: '00:23:7A:F7:A0:D0',
                user: 'COMPUTER-2',
                download: 654,
                upload: 210,
                firstSeen: 1320183002,
                lastSeen: 1322713801,
                year: 2011,
                month: 11,
                total: 864,
                days: 30,
                average: 28.8,
                percent: 0,
            },
            {
                id: 34,
                IP: fromIP('192.168.1.24'),
                MAC: '00:27:10:0E:B5:60',
                user: 'COMPUTER-4',
                download: 56729,
                upload: 8382,
                firstSeen: 1322274602,
                lastSeen: 1322407802,
                year: 2011,
                month: 11,
                total: 65111,
                days: 2,
                average: 32555.5,
                percent: 0.6,
            },
        ];
        const actual = await API.getUsageByUser(2011, 'November');
        expect(actual.usage).toEqual(expected);
    });

    it('should return usage data by user with filter using IP', async () => {
        const expected = [
            {
                id: 38,
                IP: fromIP('192.168.1.21'),
                MAC: '00:23:7A:F7:A0:D0',
                user: 'COMPUTER-2',
                download: 654,
                upload: 210,
                firstSeen: 1320183002,
                lastSeen: 1322713801,
                year: 2011,
                month: 11,
                total: 864,
                days: 30,
                average: 28.8,
                percent: 1.3,
            },
            {
                id: 34,
                IP: fromIP('192.168.1.24'),
                MAC: '00:27:10:0E:B5:60',
                user: 'COMPUTER-4',
                download: 56729,
                upload: 8382,
                firstSeen: 1322274602,
                lastSeen: 1322407802,
                year: 2011,
                month: 11,
                total: 65111,
                days: 2,
                average: 32555.5,
                percent: 98.7,
            },
        ];
        const actual = await API.getUsageByUser(2011, 'November', '.2');
        expect(actual.usage).toEqual(expected);
    });

    it('should return usage data by user with filter using MAC', async () => {
        const expected = [
            {
                id: 36,
                IP: fromIP('192.168.1.12'),
                MAC: '00:26:9E:C4:A0:40',
                user: 'COMPUTER-5',
                download: 2734650,
                upload: 246716,
                firstSeen: 1320184802,
                lastSeen: 1322701201,
                year: 2011,
                month: 11,
                total: 2981366,
                days: 30,
                average: 99378.867,
                percent: 81.5,
            },
            {
                id: 35,
                IP: fromIP('192.168.1.15'),
                MAC: '00:1A:A0:C7:19:08',
                user: 'COMPUTER-9',
                download: 655493,
                upload: 22010,
                firstSeen: 1321403402,
                lastSeen: 1322701201,
                year: 2011,
                month: 11,
                total: 677503,
                days: 16,
                average: 42343.938,
                percent: 18.5,
            },
            {
                id: 38,
                IP: fromIP('192.168.1.21'),
                MAC: '00:23:7A:F7:A0:D0',
                user: 'COMPUTER-2',
                download: 654,
                upload: 210,
                firstSeen: 1320183002,
                lastSeen: 1322713801,
                year: 2011,
                month: 11,
                total: 864,
                days: 30,
                average: 28.8,
                percent: 0,
            },
        ];
        const actual = await API.getUsageByUser(2011, 'November', ':A0');
        expect(actual.usage).toEqual(expected);
    });

    it('should return usage data by user with filter using user', async () => {
        const expected = [
            {
                id: 38,
                IP: fromIP('192.168.1.21'),
                MAC: '00:23:7A:F7:A0:D0',
                user: 'COMPUTER-2',
                download: 654,
                upload: 210,
                firstSeen: 1320183002,
                lastSeen: 1322713801,
                year: 2011,
                month: 11,
                total: 864,
                days: 30,
                average: 28.8,
                percent: 100,
            },
        ];
        const actual = await API.getUsageByUser(2011, 'November', '-2');
        expect(actual.usage).toEqual(expected);
    });

    it('should return total by user', async () => {
        const expected = { id: 11, download: 10920971, upload: 693868, total: 11614839, average: 387161.3, days: 30 };
        const actual = await API.getUsageByUser(2011, 'November');
        expect(JSON.stringify(actual.total)).toEqual(JSON.stringify(expected));
    });

    it('should return zero percent when the total usage is zero', async () => {
        const zeroUsage = [
            new Data(0, '2020-01', '192.168.1.10', '00:1C:25:27:9B:AE', 'COMPUTER-1', 0, 0, 1577836800, 1577836800),
            new Data(1, '2020-01', '192.168.1.11', '00:1C:25:27:9B:AF', 'COMPUTER-2', 0, 0, 1577836800, 1577836800),
        ];
        // the store caches for 10 minutes, move the clock past it to force a reload
        const expire = () => vi.setSystemTime(new Date(Date.now() + 11 * 60 * 1000));
        vi.useFakeTimers({ toFake: ['Date'] });
        const request = vi.spyOn(usage, 'request').mockResolvedValue(zeroUsage);
        expire();
        try {
            const byUser = await API.getUsageByUser(2020, 'January');
            expect(byUser.total.total).toEqual(0);
            expect(byUser.usage[0]?.percent).toEqual(0);

            const byMonth = await API.getUsageByMonth(2020);
            expect(byMonth.total.total).toEqual(0);
            expect(byMonth.usage[0]?.percent).toEqual(0);
        } finally {
            // reload the demo data so the cached zero usage does not leak into the other tests
            request.mockRestore();
            expire();
            await API.getYears();
            vi.useRealTimers();
        }
    });

    it('should not mutate cached data when getUsageByUser is called multiple times', async () => {
        const firstCall = await API.getUsageByUser(2011, 'November');
        const firstResultPercent = firstCall.usage[0]?.percent;
        expect(firstResultPercent).toBeDefined();

        const secondCall = await API.getUsageByUser(2011, 'November');

        expect(firstCall.usage[0]?.percent).toEqual(firstResultPercent);
        expect(secondCall.usage[0]?.percent).toEqual(firstResultPercent);
        expect(firstCall.usage).not.toBe(secondCall.usage);
    });

    it('should not mutate cached data when getUsageByMonth is called multiple times', async () => {
        const firstCall = await API.getUsageByMonth(2011);
        const firstResultPercent = firstCall.usage[0]?.percent;
        expect(firstResultPercent).toBeDefined();

        const secondCall = await API.getUsageByMonth(2011);

        expect(firstCall.usage[0]?.percent).toEqual(firstResultPercent);
        expect(secondCall.usage[0]?.percent).toEqual(firstResultPercent);
        expect(firstCall.usage).not.toBe(secondCall.usage);
    });

    describe('with loaded data', () => {
        const reloadTime = 10 * 60 * 1000;
        let currentTime = new Date(2100, 0, 15, 12, 0, 0).getTime();

        const createData = (id: number, date: string, ip: string, user = 'COMPUTER-1'): Data =>
            new Data(id, date, ip, '00:1C:25:27:9B:AE', user, 100, 50, 1577836800, 1577836800);

        const advanceTime = (milliseconds: number) => {
            currentTime += milliseconds;
            vi.setSystemTime(currentTime);
        };

        const loadData = (records: Data[]) => {
            const request = vi.spyOn(usage, 'request').mockResolvedValue(records);
            advanceTime(reloadTime);
            return request;
        };

        beforeEach(() => {
            vi.useFakeTimers({ toFake: ['Date'] });
            vi.setSystemTime(currentTime);
        });

        afterEach(async () => {
            vi.restoreAllMocks();
            advanceTime(reloadTime);
            await API.getYears();
            vi.useRealTimers();
        });

        it('should order months descending regardless of IP order', async () => {
            // Arrange
            loadData([
                createData(0, '2020-03', '192.168.1.10'),
                createData(1, '2020-05', '192.168.1.12'),
                createData(2, '2020-04', '192.168.1.11'),
            ]);
            // Act
            const actual = await API.getMonths(2020);
            // Assert
            expect(actual).toEqual(['May', 'April', 'March']);
        });

        it('should order usage by user by IP ascending regardless of id order', async () => {
            // Arrange
            loadData([
                createData(0, '2020-01', '192.168.1.12'),
                createData(1, '2020-01', '192.168.1.10'),
                createData(2, '2020-01', '192.168.1.11'),
            ]);
            // Act
            const actual = await API.getUsageByUser(2020, 'January');
            // Assert
            expect(actual.usage.map((entry) => entry.id)).toEqual([1, 2, 0]);
        });

        it('should order usage by user by id descending when the IP is the same', async () => {
            // Arrange
            loadData([
                createData(1, '2020-01', '192.168.1.10'),
                createData(3, '2020-01', '192.168.1.10'),
                createData(2, '2020-01', '192.168.1.10'),
            ]);
            // Act
            const actual = await API.getUsageByUser(2020, 'January');
            // Assert
            expect(actual.usage.map((entry) => entry.id)).toEqual([3, 2, 1]);
        });

        it('should order usage by user with IPv6 addresses after IPv4 addresses', async () => {
            // Arrange
            loadData([
                createData(0, '2020-01', '2001:db8::2'),
                createData(1, '2020-01', '192.168.1.10'),
                createData(2, '2020-01', '2001:db8::1'),
            ]);
            // Act
            const actual = await API.getUsageByUser(2020, 'January');
            // Assert
            expect(actual.usage.map((entry) => entry.id)).toEqual([1, 2, 0]);
        });

        it('should filter usage by user using an IPv6 address', async () => {
            // Arrange
            loadData([createData(0, '2020-01', '2001:db8::2'), createData(1, '2020-01', '192.168.1.10')]);
            // Act
            const actual = await API.getUsageByUser(2020, 'January', 'DB8::2');
            // Assert
            expect(actual.usage.map((entry) => entry.id)).toEqual([0]);
        });

        it('should reuse cached data before the reload time', async () => {
            // Arrange
            const request = loadData([createData(0, '2020-01', '192.168.1.10')]);
            await API.getYears();
            request.mockResolvedValue([createData(0, '2021-01', '192.168.1.10')]);
            advanceTime(reloadTime - 1);
            // Act
            const actual = await API.getYears();
            // Assert
            expect(actual).toEqual([2020]);
            expect(request).toHaveBeenCalledTimes(1);
        });

        it('should reload data when the reload time is reached', async () => {
            // Arrange
            const request = loadData([createData(0, '2020-01', '192.168.1.10')]);
            await API.getYears();
            request.mockResolvedValue([createData(0, '2021-01', '192.168.1.10')]);
            advanceTime(reloadTime);
            // Act
            const actual = await API.getYears();
            // Assert
            expect(actual).toEqual([2021]);
            expect(request).toHaveBeenCalledTimes(2);
        });

        it('should ignore case when filtering by user', async () => {
            // Arrange
            loadData([
                createData(0, '2020-01', '192.168.1.10', 'Living-Room'),
                createData(1, '2020-01', '192.168.1.11', 'Kitchen'),
            ]);
            // Act
            const actual = await API.getUsageByUser(2020, 'January', 'LIVING-room');
            // Assert
            expect(actual.usage.map((entry) => entry.user)).toEqual(['Living-Room']);
        });
    });
});
