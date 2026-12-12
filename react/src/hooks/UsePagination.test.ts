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
import usePagination from './UsePagination';
import { clearMemories } from './Memory';

describe('UsePagination', () => {
    beforeEach(() => clearMemories());

    it('should initialize', async () => {
        const { result } = renderHook(() => usePagination(50));
        await waitFor(() => {
            expect(result.current.page).toEqual(0);
            expect(result.current.rowsPerPage).toEqual(12);
            expect(result.current.pagination).toMatchObject({ count: 50, minimum: 12, page: 0, rowsPerPage: 12 });
        });
    });

    it('changing page should change page', async () => {
        const { result } = renderHook(() => usePagination(50));
        await waitFor(() => {
            act(() => result.current.setPage(2));
            expect(result.current.page).toEqual(2);
            expect(result.current.pagination.page).toEqual(2);
        });
    });

    it('onPageChange should change page', () => {
        const { result } = renderHook(() => usePagination(50));
        act(() => result.current.pagination.onPageChange(null, 3));
        expect(result.current.page).toEqual(3);
    });

    it('onRowsPerPageChange should change rowsPerPage and reset page', () => {
        const { result } = renderHook(() => usePagination(50));
        act(() => result.current.setPage(2));
        act(() => result.current.pagination.onRowsPerPageChange({ target: { value: '20' } } as ChangeEvent<HTMLInputElement>));
        expect(result.current.rowsPerPage).toEqual(20);
        expect(result.current.pagination.rowsPerPage).toEqual(20);
        expect(result.current.page).toEqual(0);
    });

    const changeRowsPerPage = (result: { current: ReturnType<typeof usePagination> }, value: string) =>
        act(() => result.current.pagination.onRowsPerPageChange({ target: { value } } as ChangeEvent<HTMLInputElement>));

    it('remembers rowsPerPage between mounts that share a key', () => {
        const first = renderHook(() => usePagination(50, 'shared'));
        changeRowsPerPage(first.result, '24');
        first.unmount();
        const second = renderHook(() => usePagination(50, 'shared'));
        expect(second.result.current.rowsPerPage).toEqual(24);
        expect(second.result.current.page).toEqual(0);
    });

    it('does not share rowsPerPage between different keys', () => {
        const first = renderHook(() => usePagination(50, 'one'));
        changeRowsPerPage(first.result, '24');
        const second = renderHook(() => usePagination(50, 'two'));
        expect(second.result.current.rowsPerPage).toEqual(12);
    });

    it('does not remember rowsPerPage without a key', () => {
        const first = renderHook(() => usePagination(50));
        changeRowsPerPage(first.result, '24');
        first.unmount();
        const second = renderHook(() => usePagination(50));
        expect(second.result.current.rowsPerPage).toEqual(12);
    });
});
