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
import type { ApexAxisChartSeries, ApexOptions } from 'apexcharts';
import { toGBytes } from '@utils';
import { usePagination } from '@hooks';
import type { PaginationControls } from '@hooks';
import { useUsageByYear } from '.';

interface UsageByYearGraphState {
    options: ApexOptions;
    series: ApexAxisChartSeries;
    loading: boolean;
    error: string | null;
    pagination: PaginationControls;
}

const useUsageByYearGraph = (): UsageByYearGraphState => {
    const { data, loading, error } = useUsageByYear();
    const { page, rowsPerPage, pagination } = usePagination(data ? data.length : 0, 'year');
    const [options, setOptions] = useState<ApexOptions>({});
    const [series, setSeries] = useState<ApexAxisChartSeries>([]);

    useEffect(() => {
        if (data) {
            const pageData = data.slice(page * rowsPerPage, (page + 1) * rowsPerPage);
            setOptions({
                chart: {
                    id: 'usage-by-year',
                    toolbar: {
                        show: false,
                    },
                },
                xaxis: {
                    categories: pageData.map((element) => element.id),
                },
            });

            setSeries([
                {
                    name: 'Total Usage',
                    data: pageData.map((element) => Math.round(toGBytes(element.total))),
                },
            ]);
        }
    }, [data, page, rowsPerPage]);

    return { options, series, loading, error, pagination };
};

export default useUsageByYearGraph;
