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
import type { ChangeEvent } from 'react';
import { clearMemories } from '@hooks/Memory';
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
            expect(result.current.pagination).toMatchObject({ count: 3, minimum: 12, rowsPerPage: 12, page: 0 });
        });
    });

    it('should show the newest years on the first page and older years on the next', async () => {
        const { result } = renderHook(useUsageByYearGraph);
        await waitFor(() => expect(result.current.pagination.count).toBe(3));

        act(() => {
            result.current.pagination.onRowsPerPageChange({ target: { value: '2' } } as ChangeEvent<HTMLInputElement>);
        });
        await waitFor(() => {
            expect(result.current.pagination).toMatchObject({ rowsPerPage: 2, page: 0 });
            expect(result.current.options).toEqual(expectedOptions([2013, 2012]));
            expect(result.current.series).toEqual([{ name: 'Total Usage', data: [640, 437] }]);
        });

        act(() => {
            result.current.pagination.onPageChange(null, 1);
        });
        await waitFor(() => {
            expect(result.current.pagination.page).toBe(1);
            expect(result.current.options).toEqual(expectedOptions([2011]));
            expect(result.current.series).toEqual([{ name: 'Total Usage', data: [151] }]);
        });
    });
});
