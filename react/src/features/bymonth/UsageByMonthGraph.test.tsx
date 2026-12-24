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

import { fireEvent, render, screen, within } from '@testing-library/react';
import '@testing-library/jest-dom';
import { ThemeProvider, createTheme } from '@mui/material/styles';
import UsageByMonthGraph from './UsageByMonthGraph';
import useUsageByMonthGraph from './UseUsageByMonthGraph';
import { elementById } from '@test-utils';

vi.mock('@components/graph/Graph');
vi.mock('@features/bymonth/UseUsageByMonthGraph');

describe('UsageByMonthGraph', () => {
    const data = {
        options: {},
        series: [],
        years: [2020, 2021, 2022],
        year: 2021,
        setYear: vi.fn(),
        loading: false,
        error: null,
    };

    beforeEach(() => {
        vi.mocked(useUsageByMonthGraph).mockReturnValue(data);
    });

    const theme = createTheme();

    const renderComponent = () =>
        render(
            <ThemeProvider theme={theme}>
                <UsageByMonthGraph />
            </ThemeProvider>
        );

    it('renders loading state', () => {
        vi.mocked(useUsageByMonthGraph).mockReturnValue({ ...data, loading: true });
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
        vi.mocked(useUsageByMonthGraph).mockReturnValue({ ...data, error: 'Failed to load data' });

        // Act
        renderComponent();

        // Assert
        expect(screen.getByRole('alert')).toHaveTextContent('Failed to load data');
        expect(screen.getByTestId('month-year-graph')).toBeInTheDocument();
        expect(screen.queryByTestId('test-graph-id')).not.toBeInTheDocument();
    });

    it('renders year selector', () => {
        renderComponent();
        const container = screen.getByTestId('month-year-graph');
        expect(container).toBeInTheDocument();
        const { getByText } = within(container);
        expect(getByText('2021')).toBeInTheDocument();
    });

    it('handles year selector', () => {
        const { container } = renderComponent();
        const select = elementById(container, '#month-year-graph');
        fireEvent.mouseDown(select);
        fireEvent.click(screen.getByRole('option', { name: '2022' }));
        expect(useUsageByMonthGraph().setYear).toHaveBeenCalledWith(2022);
    });

    it('displays correct graph options and series', () => {
        vi.mocked(useUsageByMonthGraph).mockReturnValue({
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
