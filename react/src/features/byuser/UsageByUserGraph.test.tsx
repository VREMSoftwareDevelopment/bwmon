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

import { render, screen, within, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';
import { ThemeProvider, createTheme } from '@mui/material/styles';
import { Search } from '@components';
import UsageByUserGraph from './UsageByUserGraph';
import useUsageByUserGraph from './UseUsageByUserGraph';
import { elementById } from '@test-utils';

vi.mock('@components/graph/Graph');
vi.mock('@components/inputs/Search');
vi.mock('@features/byuser/UseUsageByUserGraph');

describe('UsageByUserGraph', () => {
    const data = {
        options: {},
        series: [],
        years: [2020, 2021, 2022],
        year: 2021,
        setYear: vi.fn(),
        months: ['January', 'February', 'March'],
        month: 'February',
        setMonth: vi.fn(),
        filter: '',
        setFilter: vi.fn(),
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
        vi.mocked(useUsageByUserGraph).mockReturnValue(data);
    });

    const theme = createTheme();

    const renderComponent = () =>
        render(
            <ThemeProvider theme={theme}>
                <UsageByUserGraph />
            </ThemeProvider>
        );

    it('renders loading state', () => {
        vi.mocked(useUsageByUserGraph).mockReturnValue({ ...data, loading: true });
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
        vi.mocked(useUsageByUserGraph).mockReturnValue({ ...data, error: 'Failed to load data' });

        // Act
        renderComponent();

        // Assert
        expect(screen.getByRole('alert')).toHaveTextContent('Failed to load data');
        expect(screen.getByTestId('user-graph-toolbar')).toBeInTheDocument();
        expect(screen.queryByTestId('test-graph-id')).not.toBeInTheDocument();
    });

    it('renders year selector', () => {
        renderComponent();
        const container = screen.getByTestId('user-year-graph');
        expect(container).toBeInTheDocument();
        const { getByText } = within(container);
        expect(getByText('2021')).toBeInTheDocument();
    });

    it('handles year selector', () => {
        const { container } = renderComponent();
        const select = elementById(container, '#user-year-graph');
        fireEvent.mouseDown(select);
        fireEvent.click(screen.getByRole('option', { name: '2020' }));
        expect(useUsageByUserGraph().setYear).toHaveBeenCalledWith(2020);
    });

    it('renders month selector', () => {
        renderComponent();
        const container = screen.getByTestId('user-month-graph');
        expect(container).toBeInTheDocument();
        const { getByText } = within(container);
        expect(getByText('February')).toBeInTheDocument();
    });

    it('handles month selector', () => {
        const { container } = renderComponent();
        const select = elementById(container, '#user-month-graph');
        fireEvent.mouseDown(select);
        fireEvent.click(screen.getByRole('option', { name: 'January' }));
        expect(useUsageByUserGraph().setMonth).toHaveBeenCalledWith('January');
    });

    it('displays correct graph options and series', () => {
        vi.mocked(useUsageByUserGraph).mockReturnValue({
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

    it('renders pagination and passes page changes to the hook', () => {
        const onPageChange = vi.fn();
        vi.mocked(useUsageByUserGraph).mockReturnValue({
            ...data,
            pagination: { ...data.pagination, count: 30, onPageChange },
        });
        renderComponent();
        expect(within(screen.getByTestId('user-graph-toolbar')).getByTestId('user-graph-pagination-id')).toBeInTheDocument();
        fireEvent.click(screen.getByLabelText('next page'));
        expect(onPageChange).toHaveBeenCalledWith(expect.anything(), 1);
    });

    it('handles user filter change', () => {
        vi.mocked(Search).mockImplementation(({ onChange }) => <input data-testid="user-filter-graph" onChange={onChange} />);
        renderComponent();
        fireEvent.change(screen.getByTestId('user-filter-graph'), { target: { value: 'John' } });
        expect(data.setFilter).toHaveBeenCalledWith('John');
    });
});
