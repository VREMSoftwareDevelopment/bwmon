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
import { clearMemories } from '@hooks/Memory';
import { API } from '@services';
import { toGBytes } from '@utils';
import useUsageByYearGraph from './UseUsageByYearGraph';

vi.mock('@services/Usage');

describe('UseUsageByYearGraph', () => {
    const expectedOptions = (categories: number[]) => ({
        chart: {
            id: 'usage-by-year',
            toolbar: {
                show: false,
            },
        },
        xaxis: {
            categories,
        },
    });

    beforeEach(() => clearMemories());

    it('should initialize', async () => {
        const expectedSeries = [
            {
                name: 'Total Usage',
                data: [640, 437, 151],
            },
        ];

        const { result } = renderHook(useUsageByYearGraph);
        await waitFor(() => {
            expect(result.current.options).toEqual(expectedOptions([2013, 2012, 2011]));
            expect(result.current.series).toEqual(expectedSeries);
            expect(result.current.loading).toBeFalsy();
            expect(result.current.error).toBeNull();
            expect(result.current.pagination).toMatchObject({ count: 3, minimum: 12, rowsPerPage: 3, page: 0 });
        });
    });

    it('should return error when API.getUsageByYear fails', async () => {
        // Arrange
        const errorMessage = 'API Error';
        vi.spyOn(API, 'getUsageByYear').mockRejectedValueOnce(new Error(errorMessage));

        // Act
        const { result } = renderHook(useUsageByYearGraph);

        // Assert
        await waitFor(() => {
            expect(result.current.error).toEqual(errorMessage);
            expect(result.current.loading).toBeFalsy();
        });
    });

    describe('with more years than one page', () => {
        const years = Array.from({ length: 13 }, (_, index) => 2013 - index);
        const usageByYear = years.map((year) => ({ id: year, download: 0, upload: 0, total: year, average: 0, days: 365 }));
        const totalUsage = (pageYears: number[]) => [
            { name: 'Total Usage', data: pageYears.map((year) => Math.round(toGBytes(year))) },
        ];

        beforeEach(() => {
            vi.spyOn(API, 'getUsageByYear').mockResolvedValue(usageByYear);
        });

        afterEach(() => {
            vi.restoreAllMocks();
        });

        it('should show the newest years on the first page', async () => {
            // Arrange
            const firstPageYears = years.slice(0, 12);

            // Act
            const { result } = renderHook(useUsageByYearGraph);

            // Assert
            await waitFor(() => {
                expect(result.current.pagination).toMatchObject({ count: 13, rowsPerPage: 12, page: 0 });
                expect(result.current.options).toEqual(expectedOptions(firstPageYears));
                expect(result.current.series).toEqual(totalUsage(firstPageYears));
            });
        });

        it('should show the older years on the next page', async () => {
            // Arrange
            const nextPageYears = years.slice(12);
            const { result } = renderHook(useUsageByYearGraph);
            await waitFor(() => expect(result.current.pagination.count).toBe(13));

            // Act
            act(() => {
                result.current.pagination.onPageChange(null, 1);
            });

            // Assert
            await waitFor(() => {
                expect(result.current.pagination.page).toBe(1);
                expect(result.current.options).toEqual(expectedOptions(nextPageYears));
                expect(result.current.series).toEqual(totalUsage(nextPageYears));
            });
        });
    });
});
