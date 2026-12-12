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

/**
 * In-memory storage that lets views remember a selection while navigating between tabs.
 * Values are kept until the page is reloaded.
 */
const memories: Map<string, unknown>[] = [];

const createMemory = <T>(): Map<string, T> => {
    const memory = new Map<string, T>();
    memories.push(memory);
    return memory;
};

const clearMemories = () => memories.forEach((memory) => memory.clear());

const rememberedOrFirst = <T>(remembered: T | undefined, available: readonly T[]): T | undefined =>
    remembered !== undefined && available.includes(remembered) ? remembered : available[0];

export { createMemory, clearMemories, rememberedOrFirst };
