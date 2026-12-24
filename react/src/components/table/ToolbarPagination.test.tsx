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
import ToolbarPagination from './ToolbarPagination';

describe('ToolbarPagination', () => {
    const onPageChange = vi.fn();

    const renderComponent = () =>
        render(
            <ThemeProvider theme={createTheme()}>
                <ToolbarPagination
                    data-testid="toolbar-pagination"
                    id="toolbar-pagination"
                    count={30}
                    page={1}
                    rowsPerPage={10}
                    minimum={10}
                    onPageChange={onPageChange}
                />
            </ThemeProvider>
        );

    it('renders the pagination with the given properties', () => {
        // Arrange
        const expected = '11–20 of 30';
        // Act
        renderComponent();
        // Assert
        const pagination = screen.getByTestId('toolbar-pagination');
        expect(pagination).toHaveAttribute('id', 'toolbar-pagination');
        expect(pagination).toHaveTextContent(expected);
    });

    it('renders the pagination as a div element', () => {
        // Arrange
        const expected = 'DIV';
        // Act
        renderComponent();
        // Assert
        expect(screen.getByTestId('toolbar-pagination').tagName).toEqual(expected);
    });

    it('aligns the pagination to the end of the toolbar', () => {
        // Arrange
        const expected = { marginLeft: 'auto' };
        // Act
        renderComponent();
        // Assert
        expect(screen.getByTestId('toolbar-pagination').parentElement).toHaveStyle(expected);
    });

    it('requests the next page when the next page button is clicked', () => {
        // Arrange
        renderComponent();
        // Act
        fireEvent.click(screen.getByLabelText('next page'));
        // Assert
        expect(onPageChange).toHaveBeenCalledWith(expect.anything(), 2);
    });
});
