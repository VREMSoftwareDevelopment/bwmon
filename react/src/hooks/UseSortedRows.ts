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

/**
 * Custom React hook that sorts table rows, selects the rows of the current page and gives the sort properties of the table header.
 */
import { useMemo } from 'react';
import type { MouseEvent } from 'react';
import { comparator, isAscending, sort } from '@utils';
import type { SortState } from './UseSort';

interface PageSelection {
    page: number;
    rowsPerPage: number;
}

interface SortHeaderProps {
    onRequestSort: (event: MouseEvent<unknown>, property: string) => void;
    ascending: boolean;
    orderBy: string;
}

type SortedRows<T> = {
    sortedData: T[];
    paginatedData: T[];
    headerProps: SortHeaderProps;
};

const useSortedRows = <T extends object>(
    values: readonly T[] | undefined,
    { ascending, setAscending, orderBy, setOrderBy }: SortState,
    pageSelection?: PageSelection
): SortedRows<T> => {
    const start = pageSelection ? pageSelection.page * pageSelection.rowsPerPage : 0;
    const end = pageSelection ? start + pageSelection.rowsPerPage : undefined;

    const onRequestSort = (event: MouseEvent<unknown>, property: string) => {
        setAscending(isAscending(orderBy, property, ascending));
        setOrderBy(property);
    };

    const sortedData = useMemo(() => (values ? sort(values, comparator<T>(ascending, orderBy)) : []), [values, ascending, orderBy]);

    const paginatedData = useMemo(() => sortedData.slice(start, end), [sortedData, start, end]);

    return { sortedData, paginatedData, headerProps: { onRequestSort, ascending, orderBy } };
};

export type { PageSelection };

export default useSortedRows;
