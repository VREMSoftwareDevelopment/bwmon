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

import { act, renderHook, waitFor } from '@testing-library/react';
import useYear from './UseYear';
import { clearMemories } from './Memory';
import { API } from '@services';

vi.mock('@services/Usage');

describe('UseYear', () => {
    const expectedYears = [2013, 2012, 2011];

    beforeEach(() => {
        clearMemories();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('should initialize', async () => {
        const { result } = renderHook(useYear);
        await waitFor(() => {
            expect(result.current.years?.length).toEqual(expectedYears.length);
            expect(result.current.years).toEqual(expectedYears);
            expect(result.current.year).toEqual(expectedYears[0]);
        });
    });

    it('changing year should change year', async () => {
        const expected = expectedYears[expectedYears.length - 1];
        const { result } = renderHook(useYear);
        await waitFor(() => {
            act(() => result.current.setYear(expected));
            expect(result.current.year).toEqual(expected);
        });
    });

    it('should not change year if set to a value not in years', async () => {
        const invalidYear = 1999;
        const { result } = renderHook(useYear);
        await waitFor(() => {
            const initialYear = result.current.year;
            act(() => result.current.setYear(invalidYear));
            expect(result.current.year).toEqual(initialYear);
        });
    });

    it('should not change year if set to the current year', async () => {
        const { result } = renderHook(useYear);
        await waitFor(() => {
            const initialYear = result.current.year;
            act(() => result.current.setYear(initialYear));
            expect(result.current.year).toEqual(initialYear);
        });
    });

    it('should be loading until API.getYears resolves', async () => {
        const { result } = renderHook(useYear);
        expect(result.current.loading).toBeTruthy();
        await waitFor(() => {
            expect(result.current.years).toEqual(expectedYears);
            expect(result.current.loading).toBeFalsy();
        });
    });

    it('should stop loading when API.getYears fails', async () => {
        const errorMessage = 'API Error';
        vi.spyOn(API, 'getYears').mockRejectedValueOnce(new Error(errorMessage));
        const { result } = renderHook(useYear);
        expect(result.current.loading).toBeTruthy();
        await waitFor(() => {
            expect(result.current.error).toEqual(errorMessage);
            expect(result.current.loading).toBeFalsy();
        });
    });

    it('should set error when API fails', async () => {
        const errorMessage = 'API Error';
        vi.spyOn(API, 'getYears').mockRejectedValueOnce(new Error(errorMessage));
        const { result } = renderHook(useYear);
        await waitFor(() => {
            expect(result.current.error).toEqual(errorMessage);
            expect(result.current.years).toBeUndefined();
            expect(result.current.year).toBeUndefined();
        });
    });

    it('should set error when API rejects with a non Error value', async () => {
        const rejection = 'API String Failure';
        vi.spyOn(API, 'getYears').mockRejectedValueOnce(rejection);
        const { result } = renderHook(useYear);
        await waitFor(() => {
            expect(result.current.error).toEqual(rejection);
            expect(result.current.years).toBeUndefined();
            expect(result.current.year).toBeUndefined();
        });
    });

    it('should remember year for views sharing a key', async () => {
        const first = renderHook(() => useYear('test'));
        await waitFor(() => expect(first.result.current.year).toEqual(expectedYears[0]));
        act(() => first.result.current.setYear(2011));
        await waitFor(() => expect(first.result.current.year).toEqual(2011));
        first.unmount();

        const second = renderHook(() => useYear('test'));
        await waitFor(() => expect(second.result.current.year).toEqual(2011));
        second.unmount();

        const other = renderHook(() => useYear('other'));
        await waitFor(() => expect(other.result.current.year).toEqual(expectedYears[0]));
    });

    it('should not remember year without a key', async () => {
        const first = renderHook(() => useYear());
        await waitFor(() => expect(first.result.current.year).toEqual(expectedYears[0]));
        act(() => first.result.current.setYear(2011));
        first.unmount();

        const second = renderHook(() => useYear());
        await waitFor(() => expect(second.result.current.year).toEqual(expectedYears[0]));
    });

    it('should select the newest year when a year was added after the default year was shown', async () => {
        // Arrange
        const newestYear = 2014;
        const first = renderHook(() => useYear('test'));
        await waitFor(() => expect(first.result.current.year).toEqual(expectedYears[0]));
        first.unmount();
        vi.spyOn(API, 'getYears').mockResolvedValue([newestYear, ...expectedYears]);

        // Act
        const second = renderHook(() => useYear('test'));

        // Assert
        await waitFor(() => expect(second.result.current.years).toContain(newestYear));
        expect(second.result.current.year).toEqual(newestYear);
    });

    it('should select the first year when the remembered year is no longer in years', async () => {
        // Arrange
        const remainingYears = [2013, 2012];
        const first = renderHook(() => useYear('test'));
        await waitFor(() => expect(first.result.current.year).toEqual(expectedYears[0]));
        act(() => first.result.current.setYear(2011));
        await waitFor(() => expect(first.result.current.year).toEqual(2011));
        first.unmount();
        vi.spyOn(API, 'getYears').mockResolvedValue(remainingYears);

        // Act
        const second = renderHook(() => useYear('test'));

        // Assert
        await waitFor(() => expect(second.result.current.years).toEqual(remainingYears));
        expect(second.result.current.year).toEqual(remainingYears[0]);
    });

    it('should remember a year selected with an updater function', async () => {
        // Arrange
        const first = renderHook(() => useYear('test'));
        await waitFor(() => expect(first.result.current.year).toEqual(2013));

        // Act
        act(() => first.result.current.setYear(() => 2011));
        first.unmount();
        const second = renderHook(() => useYear('test'));

        // Assert
        await waitFor(() => expect(second.result.current.year).toEqual(2011));
    });
});
