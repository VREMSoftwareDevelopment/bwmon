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
 * Custom React hook for managing pagination state.
 */
import { useState } from 'react';
import type { ChangeEventHandler, Dispatch, MouseEvent, SetStateAction } from 'react';
import { lastPage, rowsPerPageOptions } from '@components/table/Pagination';
import { createMemory } from './Memory';

interface PaginationControls {
    count: number;
    minimum: number;
    rowsPerPage: number;
    page: number;
    onPageChange: (event: MouseEvent<HTMLButtonElement> | null, newPage: number) => void;
    onRowsPerPageChange: ChangeEventHandler<HTMLInputElement | HTMLTextAreaElement>;
}

interface PaginationState {
    page: number;
    setPage: Dispatch<SetStateAction<number>>;
    rowsPerPage: number;
    pagination: PaginationControls;
}

const rowsPerPageMin = 12;

const rememberedRowsPerPage = createMemory<number>();

const availableRowsPerPage = (selected: number, count: number): number => {
    if (count === 0) {
        return selected;
    }
    const minimum = Math.min(rowsPerPageMin, count);
    return (
        rowsPerPageOptions(minimum, count)
            .filter((option) => option <= selected)
            .pop() ?? minimum
    );
};

const usePagination = (count: number, key?: string): PaginationState => {
    const [selectedPage, setPage] = useState(0);
    const [selectedRowsPerPage, setRowsPerPage] = useState(() => (key && rememberedRowsPerPage.get(key)) || rowsPerPageMin);
    const rowsPerPage = availableRowsPerPage(selectedRowsPerPage, count);
    const page = Math.max(0, Math.min(selectedPage, lastPage(count, rowsPerPage)));

    const onPageChange = (event: MouseEvent<HTMLButtonElement> | null, newPage: number) => setPage(newPage);

    const onRowsPerPageChange: ChangeEventHandler<HTMLInputElement | HTMLTextAreaElement> = (event) => {
        const value = Number(event.target.value);
        if (key) {
            rememberedRowsPerPage.set(key, value);
        }
        setRowsPerPage(value);
        setPage(0);
    };

    return {
        page,
        setPage,
        rowsPerPage,
        pagination: { count, minimum: rowsPerPageMin, rowsPerPage, page, onPageChange, onRowsPerPageChange },
    };
};

export type { PaginationControls, PaginationState };

export default usePagination;
