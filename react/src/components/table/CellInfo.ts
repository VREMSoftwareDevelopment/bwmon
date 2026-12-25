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

import type { TableCellProps } from '@mui/material';

export type CellAlign = TableCellProps['align'];

export type CellValue = string | number | bigint;

export type CellConvert = (value: CellValue) => string;

export default class CellInfo<T extends object> {
    constructor(
        readonly id: keyof T & string,
        readonly sortable: boolean,
        readonly align: CellAlign,
        readonly label: string,
        readonly footer: boolean,
        readonly convert?: CellConvert
    ) {}
}
