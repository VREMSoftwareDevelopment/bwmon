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
import { toMonth, toGBytes } from '@utils';
import { useUsageByMonth } from '.';

interface UsageByMonthGraphState {
    options: ApexOptions;
    series: ApexAxisChartSeries;
    years: number[] | undefined;
    year: number | undefined;
    setYear: Dispatch<SetStateAction<number | undefined>>;
    loading: boolean;
    error: string | null;
}

const useUsageByMonthGraph = (): UsageByMonthGraphState => {
    const { years, year, setYear, data, loading, error } = useUsageByMonth();
    const [options, setOptions] = useState<ApexOptions>({});
    const [series, setSeries] = useState<ApexAxisChartSeries>([]);

    useEffect(() => {
        if (data) {
            setOptions({
                chart: {
                    id: 'usage-by-month',
                    toolbar: {
                        show: false,
                    },
                },
                xaxis: {
                    categories: data.usage.map((element) => toMonth(element.id)).reverse(),
                },
            });

            setSeries([
                {
                    name: 'Total Usage',
                    data: data.usage.map((element) => Math.round(toGBytes(element.total))).reverse(),
                },
            ]);
        }
    }, [data]);

    return { options, series, years, year, setYear, loading, error };
};

export default useUsageByMonthGraph;
