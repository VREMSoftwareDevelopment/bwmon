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
 * Custom React hook for managing year and month selection.
 */
import { useState, useEffect, useRef } from 'react';
import type { Dispatch, SetStateAction } from 'react';
import { API } from '@services';
import { useYear } from '@hooks';
import { toErrorMessage } from '@utils';
import { createMemory, rememberedOrFirst } from './Memory';

type YearMonthState = {
    years: number[] | undefined;
    year: number | undefined;
    setYear: Dispatch<SetStateAction<number | undefined>>;
    months: string[] | undefined;
    month: string | undefined;
    setMonth: Dispatch<SetStateAction<string | undefined>>;
    loading: boolean;
    error: string | null;
};

interface Selection {
    year: number;
    month: string;
}

const rememberedSelection = createMemory<Selection>();

const rememberSelection = (key: string | undefined, selection: Selection): void => {
    if (key) {
        rememberedSelection.set(key, selection);
    }
};

// views using the same key restore the year and month they last had selected
const useYearMonth = (key?: string): YearMonthState => {
    const { years, year, setYear, loading: yearLoading, error: yearError } = useYear(key);
    const [months, setMonths] = useState<string[]>();
    const [month, setMonth] = useState<string>();
    const [monthsLoading, setMonthsLoading] = useState(false);
    const [error, setError] = useState<string | null>(null);
    const monthsYear = useRef<number | undefined>(undefined);

    useEffect(() => {
        async function fetch(selectedYear: number) {
            try {
                setMonthsLoading(true);
                setError(null);
                const months = await API.getMonths(selectedYear);
                const saved = key ? rememberedSelection.get(key) : undefined;
                monthsYear.current = selectedYear;
                setMonths(months);
                setMonth(rememberedOrFirst(saved?.year === selectedYear ? saved.month : undefined, months));
            } catch (err) {
                setError(toErrorMessage(err));
            } finally {
                setMonthsLoading(false);
            }
        }
        if (year) {
            fetch(year);
        }
    }, [key, year]);

    const selectMonth: Dispatch<SetStateAction<string | undefined>> = (action) => {
        const selected = typeof action === 'function' ? action(month) : action;
        if (year && selected && monthsYear.current === year) {
            rememberSelection(key, { year, month: selected });
            setYear(year);
        }
        setMonth(selected);
    };

    const selectYear: Dispatch<SetStateAction<number | undefined>> = (action) => {
        const selected = typeof action === 'function' ? action(year) : action;
        if (key && selected !== year) {
            rememberedSelection.delete(key);
        }
        setYear(selected);
    };

    return {
        years,
        year,
        setYear: selectYear,
        months,
        month,
        setMonth: selectMonth,
        loading: yearLoading || monthsLoading,
        error: yearError || error,
    };
};

export default useYearMonth;
