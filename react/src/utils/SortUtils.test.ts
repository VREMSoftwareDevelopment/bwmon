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

import { comparator, isAscending, sort } from './SortUtils';

type Person = { name: string; age?: number };
type Value = { value: number };
type NullableValue = { value: number | null };
type UnknownRecord = Record<string, unknown>;

describe('SortUtils', () => {
    describe('comparator', () => {
        const alice: Person = { name: 'Alice', age: 30 };
        const bob: Person = { name: 'Bob', age: 25 };
        const data: Person[] = [alice, bob, { name: 'Charlie', age: 35 }, { name: 'Eve', age: undefined }, { name: 'Mallory' }];

        it('should sort bigint values ascending', () => {
            // Arrange
            const values = [
                { value: 0x20010db8000000000000000000000002n },
                { value: 5n },
                { value: 0x20010db8000000000000000000000001n },
            ];
            // Act
            const actual = sort(values, comparator<{ value: bigint }>(true, 'value'));
            // Assert
            expect(actual.map((entry) => entry.value)).toEqual([
                5n,
                0x20010db8000000000000000000000001n,
                0x20010db8000000000000000000000002n,
            ]);
        });

        it('ascending 1', () => {
            const a = { value: 20 };
            const b = { value: 10 };
            const fn = comparator<Value>(true, 'value');
            expect(fn(a, b)).toEqual(1);
        });

        it('ascending -1', () => {
            const a = { value: 10 };
            const b = { value: 20 };
            const fn = comparator<Value>(true, 'value');
            expect(fn(a, b)).toEqual(-1);
        });

        it('ascending 0', () => {
            const a = { value: 10 };
            const b = { value: 10 };
            const fn = comparator<Value>(true, 'value');
            expect(fn(a, b)).toEqual(0);
        });

        it('descending 1', () => {
            const a = { value: 10 };
            const b = { value: 20 };
            const fn = comparator<Value>(false, 'value');
            expect(fn(a, b)).toEqual(1);
        });

        it('descending -1', () => {
            const a = { value: 20 };
            const b = { value: 10 };
            const fn = comparator<Value>(false, 'value');
            expect(fn(a, b)).toEqual(-1);
        });

        it('descending 0', () => {
            const a = { value: 10 };
            const b = { value: 10 };
            const fn = comparator<Value>(false, 'value');
            expect(fn(a, b)).toEqual(0);
        });

        it('should sort ascending by age', () => {
            const cmp = comparator<Person>(true, 'age');
            const sorted = [...data].sort(cmp);
            expect(sorted.map((x) => x.name)).toEqual(['Bob', 'Alice', 'Charlie', 'Eve', 'Mallory']);
        });

        it('should sort descending by age', () => {
            const cmp = comparator<Person>(false, 'age');
            const sorted = [...data].sort(cmp);
            expect(sorted.map((x) => x.name)).toEqual(['Charlie', 'Alice', 'Bob', 'Eve', 'Mallory']);
        });

        it('should return 0 for unsafe key', () => {
            const cmp = comparator<UnknownRecord>(true, 'invalid');
            expect(cmp(alice, bob)).toBe(0);
        });

        it('should handle non-string keys safely', () => {
            const cmp = comparator<UnknownRecord>(true, 123 as unknown as string);
            expect(cmp(alice, bob)).toBe(0);
        });

        it('should handle keys with special characters as unsafe', () => {
            const cmp = comparator<UnknownRecord>(true, 'na-me');
            expect(cmp(alice, bob)).toBe(0);
        });
        it('should return 0 if orderBy key is missing in a', () => {
            const a = { foo: 1 };
            const b = { value: 2 };
            const fn = comparator<UnknownRecord>(true, 'value');
            expect(fn(a, b)).toEqual(0);
        });

        it('should return 0 if orderBy key is missing in b', () => {
            const a = { value: 1 };
            const b = { foo: 2 };
            const fn = comparator<UnknownRecord>(true, 'value');
            expect(fn(a, b)).toEqual(0);
        });

        it('should return 0 for empty string key', () => {
            const a = { value: 1 };
            const b = { value: 2 };
            const fn = comparator<UnknownRecord>(true, '');
            expect(fn(a, b)).toBe(0);
        });

        it('should return 0 for key with special characters', () => {
            const a = { value: 1 };
            const b = { value: 2 };
            const fn = comparator<UnknownRecord>(true, '$invalid!');
            expect(fn(a, b)).toBe(0);
        });

        it('should return 0 ascending when an existing key contains a disallowed character', () => {
            // Arrange
            const lower = { 'first-name': 'Alice' };
            const higher = { 'first-name': 'Bob' };
            const fn = comparator<UnknownRecord>(true, 'first-name');

            // Act
            const results = [fn(lower, higher), fn(higher, lower)];

            // Assert
            expect(results).toEqual([0, 0]);
        });

        it('should return 0 descending when an existing key contains a disallowed character', () => {
            // Arrange
            const lower = { 'first-name': 'Alice' };
            const higher = { 'first-name': 'Bob' };
            const fn = comparator<UnknownRecord>(false, 'first-name');

            // Act
            const results = [fn(lower, higher), fn(higher, lower)];

            // Assert
            expect(results).toEqual([0, 0]);
        });

        it('should return 0 ascending when one object only inherits the key', () => {
            // Arrange
            const inherited = Object.create({ value: 1 }) as Value;
            const own: Value = { value: 2 };
            const fn = comparator<Value>(true, 'value');

            // Act
            const results = [fn(inherited, own), fn(own, inherited)];

            // Assert
            expect(results).toEqual([0, 0]);
        });

        it('should return 0 descending when one object only inherits the key', () => {
            // Arrange
            const inherited = Object.create({ value: 1 }) as Value;
            const own: Value = { value: 2 };
            const fn = comparator<Value>(false, 'value');

            // Act
            const results = [fn(inherited, own), fn(own, inherited)];

            // Assert
            expect(results).toEqual([0, 0]);
        });

        it('should return 0 for symbol key', () => {
            const a = { value: 1 };
            const b = { value: 2 };
            const fn = comparator<UnknownRecord>(true, Symbol('value') as unknown as string);
            expect(fn(a, b)).toBe(0);
        });

        it('should return 0 if both objects missing key', () => {
            const a = { foo: 1 };
            const b = { bar: 2 };
            const fn = comparator<UnknownRecord>(true, 'value');
            expect(fn(a, b)).toBe(0);
        });

        it('should handle null values for orderBy', () => {
            const a = { value: null };
            const b = { value: 2 };
            const fn = comparator<NullableValue>(true, 'value');
            expect(fn(a, b)).toBe(-1);
        });

        it('should handle both values null for orderBy', () => {
            const a = { value: null };
            const b = { value: null };
            const fn = comparator<NullableValue>(true, 'value');
            expect(fn(a, b)).toBe(0);
        });

        it('should handle non-object arguments', () => {
            const fn = comparator<UnknownRecord>(true, 'value');
            expect(fn(42 as unknown as UnknownRecord, { value: 1 })).toBe(0);
            expect(fn({ value: 1 }, 42 as unknown as UnknownRecord)).toBe(0);
        });

        it('should preserve order if comparator always returns 0', () => {
            const arr = [{ value: 3 }, { value: 1 }, { value: 2 }];
            const cmp = () => 0;
            const sorted = sort(arr, cmp);
            expect(sorted).toEqual(arr);
        });
    });

    describe('sort', () => {
        it('ascending', () => {
            const values = [{ value: 20 }, { value: 10 }, { value: 30 }, { value: 20 }];
            const fn = comparator<Value>(true, 'value');
            const expected = [{ value: 10 }, { value: 20 }, { value: 20 }, { value: 30 }];

            const result = sort(values, fn);

            expect(result).toEqual(expected);
            expect(values !== result).toBeTruthy();
        });

        it('descending', () => {
            const values = [{ value: 20 }, { value: 10 }, { value: 30 }];
            const fn = comparator<Value>(false, 'value');
            const expected = [{ value: 30 }, { value: 20 }, { value: 10 }];

            const result = sort(values, fn);

            expect(result).toEqual(expected);
            expect(values !== result).toBeTruthy();
        });

        it('should sort using comparator', () => {
            const arr = [{ value: 3 }, { value: 1 }, { value: 2 }];
            const cmp = comparator<Value>(true, 'value');
            const sorted = sort(arr, cmp);
            expect(sorted.map((x) => x.value)).toEqual([1, 2, 3]);
        });

        it('should not mutate original array', () => {
            const arr = [{ value: 2 }, { value: 1 }];
            const cmp = comparator<Value>(true, 'value');
            const sorted = sort(arr, cmp);
            expect(arr).toEqual([{ value: 2 }, { value: 1 }]);
            expect(sorted).not.toBe(arr);
        });

        it('should handle empty array', () => {
            const cmp = comparator<Value>(true, 'value');
            expect(sort([], cmp)).toEqual([]);
        });
    });

    describe('isAscending', () => {
        it('should return true if orderBy matches property and ascending is false', () => {
            expect(isAscending('name', 'name', false)).toBeTruthy();
        });

        it('should return false if orderBy does not match property', () => {
            expect(isAscending('name', 'age', true)).toBeFalsy();
        });

        it('should return false if orderBy does not match property and ascending is false', () => {
            expect(isAscending('name', 'age', false)).toBeFalsy();
        });

        it('should return false if orderBy matches property and ascending is true', () => {
            expect(isAscending('name', 'name', true)).toBeFalsy();
        });

        it('should test isAscending for all input combinations', () => {
            expect(isAscending('foo', 'foo', true)).toBeFalsy();
            expect(isAscending('foo', 'foo', false)).toBeTruthy();
            expect(isAscending('foo', 'bar', true)).toBeFalsy();
            expect(isAscending('foo', 'bar', false)).toBeFalsy();
        });
    });
});
