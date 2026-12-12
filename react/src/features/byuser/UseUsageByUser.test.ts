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

import { act, renderHook, waitFor } from '@testing-library/react';
import { fromIPv4 } from '@utils';
import { useUsageByUser } from '.';
import { clearMemories } from '@hooks/Memory';
import { API } from '@services';

vi.mock('@services/Usage');

describe('UseUsageByUser', () => {
    const expectedYears = [2013, 2012, 2011];
    const expectedYearsCount = 3;

    beforeEach(() => {
        clearMemories();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('should initialize years', async () => {
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            expect(result.current.years?.length).toEqual(expectedYearsCount);
            expect(result.current.years).toEqual(expectedYears);
            expect(result.current.year).toEqual(expectedYears[0]);
        });
    });

    it('should initialize months', async () => {
        const expectedCount = 11;
        const expectedFirst = 'November';
        const expectedLast = 'January';
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            expect(result.current.months?.length).toEqual(expectedCount);
            expect(result.current.months?.[0]).toEqual(expectedFirst);
            expect(result.current.months?.[expectedCount - 1]).toEqual(expectedLast);
        });
    });

    it('should initialize usage', async () => {
        const expectedCount = 27;
        const expectedTotal = { average: 2910960.6, days: 30, download: 83065864, id: 11, total: 87328818, upload: 4262954 };
        const expectedFirst = {
            IP: fromIPv4('192.168.1.10'),
            MAC: '00:1C:25:27:9B:AE',
            average: 532586.133,
            days: 30,
            download: 15004318,
            firstSeen: 1383337801,
            id: 235,
            lastSeen: 1385868602,
            month: 11,
            percent: 18.3,
            total: 15977584,
            upload: 973266,
            user: 'COMPUTER-3',
            year: 2013,
        };
        const expectedLast = {
            IP: fromIPv4('192.168.2.146'),
            MAC: '0C:EE:E6:80:C8:8C',
            average: 19914.6,
            days: 30,
            download: 572601,
            firstSeen: 1383337801,
            id: 234,
            lastSeen: 1385868602,
            month: 11,
            percent: 0.7,
            total: 597438,
            upload: 24837,
            user: 'COMPUTER-27',
            year: 2013,
        };
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            expect(result.current.data?.total).toEqual(expectedTotal);
            expect(result.current.data?.usage.length).toEqual(expectedCount);
            expect(result.current.data?.usage[0]).toEqual(expectedFirst);
            expect(result.current.data?.usage[expectedCount - 1]).toEqual(expectedLast);
            expect(result.current.loading).toBeFalsy();
        });
    });

    it('changing year should change year', async () => {
        const expectedYear = expectedYears[expectedYearsCount - 1];
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            act(() => result.current.setYear(expectedYear));
            expect(result.current.year).toEqual(expectedYear);
        });
    });

    it('changing year should change months', async () => {
        const expectedYear = expectedYears[expectedYearsCount - 1];
        const expectedCount = 7;
        const expectedFirstMonth = 'December';
        const expectedLastMonth = 'June';
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            act(() => result.current.setYear(expectedYear));
            expect(result.current.months?.length).toEqual(expectedCount);
            expect(result.current.months?.[0]).toEqual(expectedFirstMonth);
            expect(result.current.months?.[expectedCount - 1]).toEqual(expectedLastMonth);
            expect(result.current.month).toEqual(expectedFirstMonth);
        });
    });

    it('changing year should change usage', async () => {
        const expectedYear = expectedYears[expectedYearsCount - 1];
        const expectedCount = 7;
        const expectedTotal = { average: 769768.258, days: 31, download: 21926209, id: 12, total: 23862816, upload: 1936607 };
        const expectedFirst = {
            IP: fromIPv4('192.168.1.10'),
            MAC: '00:1C:25:27:9B:AE',
            average: 445855.806,
            days: 31,
            download: 12805542,
            firstSeen: 1322757002,
            id: 45,
            lastSeen: 1325392201,
            month: 12,
            percent: 57.9,
            total: 13821530,
            upload: 1015988,
            user: 'COMPUTER-3',
            year: 2011,
        };
        const expectedLast = {
            IP: fromIPv4('192.168.1.25'),
            MAC: '70:D4:F2:DA:FA:C9',
            average: 88103.9,
            days: 10,
            download: 862905,
            firstSeen: 1324515601,
            id: 43,
            lastSeen: 1325352601,
            month: 12,
            percent: 3.7,
            total: 881039,
            upload: 18134,
            user: 'COMPUTER-15',
            year: 2011,
        };
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            act(() => result.current.setYear(expectedYear));
            expect(result.current.data?.total).toEqual(expectedTotal);
            expect(result.current.data?.usage.length).toEqual(expectedCount);
            expect(result.current.data?.usage[0]).toEqual(expectedFirst);
            expect(result.current.data?.usage[expectedCount - 1]).toEqual(expectedLast);
        });
    });

    it('changing month should change month', async () => {
        const expected = 'August';
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            act(() => result.current.setMonth(expected));
            expect(result.current.month).toEqual(expected);
        });
    });

    it('changing month should change usage', async () => {
        const expected = 'August';
        const expectedCount = 9;
        const expectedTotal = { average: 1182695.032, days: 31, download: 34516261, id: 8, total: 36663546, upload: 2147285 };
        const expectedFirst = {
            IP: fromIPv4('192.168.1.10'),
            MAC: '00:1C:25:27:9B:AE',
            average: 356156.3,
            days: 30,
            download: 10480930,
            firstSeen: 1375399802,
            id: 197,
            lastSeen: 1377918007,
            month: 8,
            percent: 29.1,
            total: 10684689,
            upload: 203759,
            user: 'COMPUTER-3',
            year: 2013,
        };
        const expectedLast = {
            IP: fromIPv4('192.168.1.27'),
            MAC: '10:D5:42:88:3F:A0',
            average: 32825.036,
            days: 28,
            download: 852825,
            firstSeen: 1375401602,
            id: 194,
            lastSeen: 1377802802,
            month: 8,
            percent: 2.5,
            total: 919101,
            upload: 66276,
            user: 'COMPUTER-16',
            year: 2013,
        };
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            act(() => result.current.setMonth(expected));
            expect(result.current.data?.total).toEqual(expectedTotal);
            expect(result.current.data?.usage.length).toEqual(expectedCount);
            expect(result.current.data?.usage[0]).toEqual(expectedFirst);
            expect(result.current.data?.usage[expectedCount - 1]).toEqual(expectedLast);
        });
    });

    it('changing filter should change filter', async () => {
        const expected = '20';
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            act(() => result.current.setFilter(expected));
            expect(result.current.filter).toEqual(expected);
        });
    });

    it('changing filter should change usage', async () => {
        const expected = '20';
        const expectedCount = 3;
        const expectedTotal = { average: 3911.033, days: 30, download: 113795, id: 11, total: 117331, upload: 3536 };
        const expectedFirst = {
            IP: fromIPv4('192.168.1.20'),
            MAC: '00:1A:E9:92:A5:5F',
            average: 784.933,
            days: 30,
            download: 23120,
            firstSeen: 1383337801,
            id: 242,
            lastSeen: 1385868602,
            month: 11,
            percent: 20.1,
            total: 23548,
            upload: 428,
            user: 'COMPUTER-8',
            year: 2013,
        };
        const expectedLast = {
            IP: fromIPv4('192.168.1.120'),
            MAC: '00:26:6C:A8:EE:D6',
            average: 3057.333,
            days: 30,
            download: 88863,
            firstSeen: 1383337801,
            id: 230,
            lastSeen: 1385868602,
            month: 11,
            percent: 78.2,
            total: 91720,
            upload: 2857,
            user: 'COMPUTER-21',
            year: 2013,
        };
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            act(() => result.current.setFilter(expected));
            expect(result.current.data?.total).toEqual(expectedTotal);
            expect(result.current.data?.usage.length).toEqual(expectedCount);
            expect(result.current.data?.usage[0]).toEqual(expectedFirst);
            expect(result.current.data?.usage[expectedCount - 1]).toEqual(expectedLast);
        });
    });

    it('should set error when API.getUsageByUser fails', async () => {
        const errorMessage = 'API Error';
        vi.spyOn(API, 'getUsageByUser').mockRejectedValueOnce(new Error(errorMessage));
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            expect(result.current.error).toEqual(errorMessage);
            expect(result.current.loading).toBeFalsy();
        });
    });

    it('should stop loading when API.getYears fails', async () => {
        const errorMessage = 'Years API Error';
        vi.spyOn(API, 'getYears').mockRejectedValueOnce(new Error(errorMessage));
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            expect(result.current.error).toEqual(errorMessage);
            expect(result.current.loading).toBeFalsy();
        });
    });

    it('should stop loading when API.getMonths fails', async () => {
        const errorMessage = 'Months API Error';
        vi.spyOn(API, 'getMonths').mockRejectedValueOnce(new Error(errorMessage));
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            expect(result.current.error).toEqual(errorMessage);
            expect(result.current.loading).toBeFalsy();
        });
    });

    it('should stop loading when API.getYears returns empty array', async () => {
        const getUsageByUser = vi.spyOn(API, 'getUsageByUser');
        vi.spyOn(API, 'getYears').mockResolvedValueOnce([]);
        const { result } = renderHook(useUsageByUser);
        expect(result.current.loading).toBeTruthy();
        await waitFor(() => {
            expect(result.current.years).toEqual([]);
            expect(result.current.loading).toBeFalsy();
        });
        expect(result.current.data).toBeUndefined();
        expect(result.current.error).toBeNull();
        expect(getUsageByUser).not.toHaveBeenCalled();
    });

    it('should stop loading when API.getMonths returns empty array', async () => {
        const getUsageByUser = vi.spyOn(API, 'getUsageByUser');
        vi.spyOn(API, 'getYears').mockResolvedValueOnce([2024]);
        vi.spyOn(API, 'getMonths').mockResolvedValueOnce([]);
        const { result } = renderHook(useUsageByUser);
        await waitFor(() => {
            expect(result.current.months).toEqual([]);
            expect(result.current.loading).toBeFalsy();
        });
        expect(result.current.month).toBeUndefined();
        expect(result.current.data).toBeUndefined();
        expect(result.current.error).toBeNull();
        expect(getUsageByUser).not.toHaveBeenCalled();
    });

    it('should remember year, month and filter after remount', async () => {
        const first = renderHook(useUsageByUser);
        await waitFor(() => expect(first.result.current.month).toEqual('November'));
        act(() => first.result.current.setYear(2011));
        await waitFor(() => expect(first.result.current.month).toEqual('December'));
        act(() => {
            first.result.current.setMonth('June');
            first.result.current.setFilter('COMPUTER');
        });
        await waitFor(() => expect(first.result.current.month).toEqual('June'));
        first.unmount();

        const second = renderHook(useUsageByUser);
        expect(second.result.current.filter).toEqual('COMPUTER');
        await waitFor(() => {
            expect(second.result.current.year).toEqual(2011);
            expect(second.result.current.month).toEqual('June');
        });
    });
});
