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

import { renderHook } from '@testing-library/react';
import type { MouseEvent } from 'react';
import type { SortState } from './UseSort';
import type { PageSelection } from './UseSortedRows';
import useSortedRows from './UseSortedRows';

interface Row {
    id: number;
    name: string;
}

const rows: readonly Row[] = [
    { id: 2, name: 'beta' },
    { id: 4, name: 'delta' },
    { id: 1, name: 'alpha' },
    { id: 5, name: 'epsilon' },
    { id: 3, name: 'gamma' },
];

const createSortState = (ascending: boolean, orderBy: string): SortState => ({
    ascending,
    setAscending: vi.fn(),
    orderBy,
    setOrderBy: vi.fn(),
});

const ids = (values: readonly Row[]): number[] => values.map((value) => value.id);

interface HookProps {
    values: readonly Row[] | undefined;
    sortState: SortState;
    pageSelection?: PageSelection;
}

const renderSortedRows = (initialProps: HookProps) =>
    renderHook(({ values, sortState, pageSelection }: HookProps) => useSortedRows(values, sortState, pageSelection), {
        initialProps,
    });

describe('UseSortedRows', () => {
    describe('sortedData', () => {
        it('should sort ascending by the order by property', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            // Act
            const { result } = renderSortedRows({ values: rows, sortState });
            // Assert
            expect(ids(result.current.sortedData)).toEqual([1, 2, 3, 4, 5]);
        });

        it('should sort descending by the order by property', () => {
            // Arrange
            const sortState = createSortState(false, 'name');
            // Act
            const { result } = renderSortedRows({ values: rows, sortState });
            // Assert
            expect(ids(result.current.sortedData)).toEqual([3, 5, 4, 2, 1]);
        });

        it('should not change the order of the given values', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            // Act
            renderSortedRows({ values: rows, sortState });
            // Assert
            expect(ids(rows)).toEqual([2, 4, 1, 5, 3]);
        });

        it('should return no rows when there are no values', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            // Act
            const { result } = renderSortedRows({ values: undefined, sortState });
            // Assert
            expect(result.current.sortedData).toEqual([]);
            expect(result.current.paginatedData).toEqual([]);
        });

        it('should sort again when the values change', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            const { result, rerender } = renderSortedRows({ values: rows, sortState });
            // Act
            rerender({ values: [{ id: 9, name: 'iota' }, ...rows], sortState });
            // Assert
            expect(ids(result.current.sortedData)).toEqual([1, 2, 3, 4, 5, 9]);
        });

        it('should sort again when the direction changes', () => {
            // Arrange
            const { result, rerender } = renderSortedRows({ values: rows, sortState: createSortState(true, 'id') });
            // Act
            rerender({ values: rows, sortState: createSortState(false, 'id') });
            // Assert
            expect(ids(result.current.sortedData)).toEqual([5, 4, 3, 2, 1]);
        });

        it('should sort again when the order by property changes', () => {
            // Arrange
            const { result, rerender } = renderSortedRows({ values: rows, sortState: createSortState(false, 'id') });
            // Act
            rerender({ values: rows, sortState: createSortState(false, 'name') });
            // Assert
            expect(ids(result.current.sortedData)).toEqual([3, 5, 4, 2, 1]);
        });

        it('should keep the same sorted rows when nothing changes', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            const { result, rerender } = renderSortedRows({ values: rows, sortState });
            const expected = result.current.sortedData;
            // Act
            rerender({ values: rows, sortState });
            // Assert
            expect(result.current.sortedData).toBe(expected);
        });
    });

    describe('paginatedData', () => {
        it('should return all sorted rows when there is no page selection', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            // Act
            const { result } = renderSortedRows({ values: rows, sortState });
            // Assert
            expect(ids(result.current.paginatedData)).toEqual([1, 2, 3, 4, 5]);
        });

        it('should return the rows of the first page', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            // Act
            const { result } = renderSortedRows({ values: rows, sortState, pageSelection: { page: 0, rowsPerPage: 2 } });
            // Assert
            expect(ids(result.current.paginatedData)).toEqual([1, 2]);
        });

        it('should return the rows of a middle page', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            // Act
            const { result } = renderSortedRows({ values: rows, sortState, pageSelection: { page: 1, rowsPerPage: 2 } });
            // Assert
            expect(ids(result.current.paginatedData)).toEqual([3, 4]);
        });

        it('should return the remaining rows of the last page', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            // Act
            const { result } = renderSortedRows({ values: rows, sortState, pageSelection: { page: 2, rowsPerPage: 2 } });
            // Assert
            expect(ids(result.current.paginatedData)).toEqual([5]);
        });

        it('should return the rows of the new page when the page changes', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            const { result, rerender } = renderSortedRows({ values: rows, sortState, pageSelection: { page: 0, rowsPerPage: 2 } });
            // Act
            rerender({ values: rows, sortState, pageSelection: { page: 1, rowsPerPage: 2 } });
            // Assert
            expect(ids(result.current.paginatedData)).toEqual([3, 4]);
        });

        it('should return more rows when the rows per page change', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            const { result, rerender } = renderSortedRows({ values: rows, sortState, pageSelection: { page: 0, rowsPerPage: 2 } });
            // Act
            rerender({ values: rows, sortState, pageSelection: { page: 0, rowsPerPage: 4 } });
            // Assert
            expect(ids(result.current.paginatedData)).toEqual([1, 2, 3, 4]);
        });

        it('should return the rows of the page in the new order when the direction changes', () => {
            // Arrange
            const pageSelection = { page: 0, rowsPerPage: 2 };
            const { result, rerender } = renderSortedRows({ values: rows, sortState: createSortState(true, 'id'), pageSelection });
            // Act
            rerender({ values: rows, sortState: createSortState(false, 'id'), pageSelection });
            // Assert
            expect(ids(result.current.paginatedData)).toEqual([5, 4]);
        });
    });

    describe('headerProps', () => {
        const event = {} as MouseEvent<unknown>;

        it('should give the sort direction and the order by property', () => {
            // Arrange
            const sortState = createSortState(false, 'name');
            // Act
            const { result } = renderSortedRows({ values: rows, sortState });
            // Assert
            expect(result.current.headerProps.ascending).toBe(false);
            expect(result.current.headerProps.orderBy).toEqual('name');
        });

        it('should reverse the direction when the same property is requested', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            const { result } = renderSortedRows({ values: rows, sortState });
            // Act
            result.current.headerProps.onRequestSort(event, 'id');
            // Assert
            expect(sortState.setAscending).toHaveBeenCalledWith(false);
            expect(sortState.setOrderBy).toHaveBeenCalledWith('id');
        });

        it('should sort ascending when the same property is requested and the direction is descending', () => {
            // Arrange
            const sortState = createSortState(false, 'id');
            const { result } = renderSortedRows({ values: rows, sortState });
            // Act
            result.current.headerProps.onRequestSort(event, 'id');
            // Assert
            expect(sortState.setAscending).toHaveBeenCalledWith(true);
            expect(sortState.setOrderBy).toHaveBeenCalledWith('id');
        });

        it('should sort descending by the new property when another property is requested', () => {
            // Arrange
            const sortState = createSortState(true, 'id');
            const { result } = renderSortedRows({ values: rows, sortState });
            // Act
            result.current.headerProps.onRequestSort(event, 'name');
            // Assert
            expect(sortState.setAscending).toHaveBeenCalledWith(false);
            expect(sortState.setOrderBy).toHaveBeenCalledWith('name');
        });
    });
});
