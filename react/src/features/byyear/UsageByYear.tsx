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

import { Paper, TableContainer } from '@mui/material';
import { CellInfo, ErrorMessage, Loading, Toolbar, ToolbarPagination, UsageTable } from '@components';
import type { UsageSummary } from '@services';
import { usageInGBytes } from '@utils';
import { useSortDesc, usePagination, useSortedRows } from '@hooks';
import { useUsageByYear } from '.';

const yearCell = new CellInfo<UsageSummary>('id', true, 'left', 'Year', false);

const cellInfos: CellInfo<UsageSummary>[] = [
    yearCell,
    new CellInfo<UsageSummary>('download', false, 'right', 'Down', true, usageInGBytes),
    new CellInfo<UsageSummary>('upload', false, 'right', 'Up', true, usageInGBytes),
    new CellInfo<UsageSummary>('total', true, 'right', 'Total', true, usageInGBytes),
    new CellInfo<UsageSummary>('average', false, 'right', 'Average', true, usageInGBytes),
    new CellInfo<UsageSummary>('days', false, 'left', 'Days', true),
];

const UsageByYear = () => {
    const { data, loading, error } = useUsageByYear();
    const { page, rowsPerPage, pagination } = usePagination(data ? data.length : 0, 'year');
    const sortState = useSortDesc(yearCell.id);
    const { paginatedData, headerProps } = useSortedRows(data, sortState, { page, rowsPerPage });

    const bodyProps = { values: paginatedData };

    const displayData = () =>
        data ? (
            <UsageTable prefix="year" cellInfos={cellInfos} headerProps={headerProps} bodyProps={bodyProps} showFooter={false} />
        ) : null;

    return (
        <Paper>
            <Loading isLoading={loading} />
            {error && <ErrorMessage message={error} />}
            <TableContainer>
                <Toolbar data-testid="year-toolbar">
                    <ToolbarPagination data-testid="year-pagination-id" id="year-pagination-id" {...pagination} />
                </Toolbar>
                {displayData()}
            </TableContainer>
        </Paper>
    );
};

export default UsageByYear;
