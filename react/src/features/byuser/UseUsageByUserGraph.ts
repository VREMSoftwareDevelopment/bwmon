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

import { useState, useEffect } from 'react';
import type { Dispatch, SetStateAction } from 'react';
import type { ApexAxisChartSeries, ApexOptions } from 'apexcharts';
import { toIPv4, toGBytes } from '@utils';
import { usePagination } from '@hooks';
import type { PaginationControls } from '@hooks';
import { useUsageByUser } from '.';

interface UsageByUserGraphState {
    options: ApexOptions;
    series: ApexAxisChartSeries;
    years: number[] | undefined;
    year: number | undefined;
    setYear: Dispatch<SetStateAction<number | undefined>>;
    months: string[] | undefined;
    month: string | undefined;
    setMonth: Dispatch<SetStateAction<string | undefined>>;
    filter: string;
    setFilter: Dispatch<SetStateAction<string>>;
    loading: boolean;
    error: string | null;
    pagination: PaginationControls;
}

const useUsageByUserGraph = (): UsageByUserGraphState => {
    const { years, year, setYear, months, month, setMonth, filter, setFilter, data, loading, error } = useUsageByUser();
    const { page, setPage, rowsPerPage, pagination } = usePagination(data ? data.usage.length : 0, 'user');
    const [options, setOptions] = useState<ApexOptions>({});
    const [series, setSeries] = useState<ApexAxisChartSeries>([]);

    useEffect(() => {
        setPage(0);
    }, [year, month, filter, setPage]);

    useEffect(() => {
        if (data) {
            const pageData = data.usage.slice(page * rowsPerPage, (page + 1) * rowsPerPage);
            setOptions({
                chart: {
                    id: 'usage-by-user',
                    toolbar: {
                        show: false,
                    },
                },
                xaxis: {
                    categories: pageData.map((element) => toIPv4(element.IP)),
                },
            });

            setSeries([
                {
                    name: 'Total Usage',
                    data: pageData.map((element) => Number(toGBytes(element.total).toFixed(1))),
                },
            ]);
        }
    }, [data, page, rowsPerPage]);

    return { options, series, years, year, setYear, months, month, setMonth, filter, setFilter, loading, error, pagination };
};

export default useUsageByUserGraph;
