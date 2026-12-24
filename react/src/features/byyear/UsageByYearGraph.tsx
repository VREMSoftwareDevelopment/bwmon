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

import { Box, Paper } from '@mui/material';
import { ErrorMessage, Graph, Loading, Pagination, Toolbar } from '@components';
import { useUsageByYearGraph } from '.';

const UsageByYearGraph = () => {
    const { options, series, loading, error, pagination } = useUsageByYearGraph();

    return (
        <Paper>
            <Loading isLoading={loading} />
            {error && <ErrorMessage message={error} />}
            <Toolbar data-testid="year-graph-toolbar">
                <Box sx={{ marginLeft: 'auto' }}>
                    <Pagination
                        component="div"
                        data-testid="year-graph-pagination-id"
                        id="year-graph-pagination-id"
                        {...pagination}
                    />
                </Box>
            </Toolbar>
            {!error && <Graph options={options} series={series} />}
        </Paper>
    );
};

export default UsageByYearGraph;
