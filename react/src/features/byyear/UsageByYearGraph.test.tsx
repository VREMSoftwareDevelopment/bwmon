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

import { fireEvent, render, screen } from '@testing-library/react';
import '@testing-library/jest-dom';
import { ThemeProvider, createTheme } from '@mui/material/styles';
import UsageByYearGraph from './UsageByYearGraph';
import useUsageByYearGraph from './UseUsageByYearGraph';

vi.mock('@components/graph/Graph');
vi.mock('@features/byyear/UseUsageByYearGraph');

describe('UsageByYearGraph', () => {
    const data = {
        options: {},
        series: [],
        loading: false,
        error: null,
        pagination: {
            count: 3,
            minimum: 12,
            rowsPerPage: 12,
            page: 0,
            onPageChange: vi.fn(),
            onRowsPerPageChange: vi.fn(),
        },
    };

    beforeEach(() => {
        vi.mocked(useUsageByYearGraph).mockReturnValue(data);
    });

    const theme = createTheme();

    const renderComponent = () =>
        render(
            <ThemeProvider theme={theme}>
                <UsageByYearGraph />
            </ThemeProvider>
        );

    it('renders loading state', () => {
        vi.mocked(useUsageByYearGraph).mockReturnValue({ ...data, loading: true });
        renderComponent();
        expect(screen.getByText('Loading...')).toBeInTheDocument();
    });

    it('renders graph when data is loaded', () => {
        renderComponent();
        expect(screen.getByTestId('test-graph-id')).toBeInTheDocument();
        expect(screen.queryByRole('alert')).not.toBeInTheDocument();
    });

    it('renders error and toolbar without graph when loading fails', () => {
        // Arrange
        vi.mocked(useUsageByYearGraph).mockReturnValue({ ...data, error: 'Failed to load data' });

        // Act
        renderComponent();

        // Assert
        expect(screen.getByRole('alert')).toHaveTextContent('Failed to load data');
        expect(screen.getByTestId('year-graph-toolbar')).toBeInTheDocument();
        expect(screen.queryByTestId('test-graph-id')).not.toBeInTheDocument();
    });

    it('renders pagination and passes page changes to the hook', () => {
        const onPageChange = vi.fn();
        vi.mocked(useUsageByYearGraph).mockReturnValue({
            ...data,
            pagination: { ...data.pagination, count: 30, onPageChange },
        });
        renderComponent();
        expect(screen.getByTestId('year-graph-toolbar')).toBeInTheDocument();
        fireEvent.click(screen.getByLabelText('next page'));
        expect(onPageChange).toHaveBeenCalledWith(expect.anything(), 1);
    });

    it('displays correct graph options and series', () => {
        vi.mocked(useUsageByYearGraph).mockReturnValue({
            ...data,
            options: { chart: { id: 'test-chart' } },
            series: [{ name: 'test-series', data: [1, 2, 3] }],
        });
        renderComponent();
        expect(screen.getByTestId('test-graph-id')).toBeInTheDocument();
        expect(screen.getByTestId('test-graph-id')).toHaveTextContent('Graph');
        expect(screen.getByTestId('test-graph-id')).toHaveTextContent('{"chart":{"id":"test-chart"}}');
        expect(screen.getByTestId('test-graph-id')).toHaveTextContent('[{"name":"test-series","data":[1,2,3]}]');
    });
});
