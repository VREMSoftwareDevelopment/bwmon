// eslint.config.mjs
import { fixupConfigRules, fixupPluginRules } from '@eslint/compat';
import react from 'eslint-plugin-react';
import reactHooks from 'eslint-plugin-react-hooks';
import _import from 'eslint-plugin-import';
import jsxA11Y from 'eslint-plugin-jsx-a11y';
import vitest from '@vitest/eslint-plugin';
import prettier from 'eslint-plugin-prettier';
import security from 'eslint-plugin-security';
import tseslint from 'typescript-eslint';
import globals from 'globals';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import js from '@eslint/js';
import { FlatCompat } from '@eslint/eslintrc';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const compat = new FlatCompat({
    baseDirectory: __dirname,
    recommendedConfig: js.configs.recommended,
    allConfig: js.configs.all,
});

export default [
    ...fixupConfigRules(
        compat.extends(
            'eslint:recommended',
            'plugin:import/errors',
            'plugin:react/recommended',
            'plugin:jsx-a11y/recommended',
            'plugin:prettier/recommended'
        )
    ),
    ...tseslint.configs.recommended,
    {
        files: ['**/*.{ts,tsx,js,mjs}'],
        plugins: {
            react: fixupPluginRules(react),
            'react-hooks': reactHooks,
            import: fixupPluginRules(_import),
            'jsx-a11y': fixupPluginRules(jsxA11Y),
            vitest,
            prettier: fixupPluginRules(prettier),
            security: fixupPluginRules(security),
        },
        languageOptions: {
            globals: {
                ...globals.browser,
                ...globals.node,
                ...vitest.environments.env.globals,
            },
            ecmaVersion: 'latest',
            sourceType: 'module',
            parserOptions: {
                ecmaFeatures: {
                    jsx: true,
                },
            },
        },
        settings: {
            react: {
                version: 'detect',
            },
            'import/core-modules': ['virtual:pwa-register'],
            'import/resolver': {
                node: true,
                alias: {
                    map: [
                        ['@components', './src/components'],
                        ['@features', './src/features'],
                        ['@hooks', './src/hooks'],
                        ['@services', './src/services'],
                        ['@test-utils', './src/test-utils'],
                        ['@utils', './src/utils'],
                    ],
                    extensions: ['.ts', '.tsx'],
                },
            },
        },
        rules: {
            'linebreak-style': 'off',
            'react/prop-types': 'off',
            'react/react-in-jsx-scope': 'off',
            'react/jsx-uses-react': 'off',
            'react-hooks/rules-of-hooks': 'error',
            'react-hooks/exhaustive-deps': 'warn',
            'no-unused-vars': 'off',
            '@typescript-eslint/no-unused-vars': [
                'error',
                {
                    vars: 'all',
                    varsIgnorePattern: '^_',
                    args: 'after-used',
                    argsIgnorePattern: '^_',
                    caughtErrors: 'all',
                    caughtErrorsIgnorePattern: '^_',
                },
            ],
            'security/detect-object-injection': 'warn',
            'security/detect-unsafe-regex': 'warn',
            'security/detect-eval-with-expression': 'warn',
            'security/detect-non-literal-fs-filename': 'warn',
            'security/detect-non-literal-require': 'warn',
            complexity: ['warn', { max: 5 }],
        },
    },
    {
        files: ['src/**/*.test.{ts,tsx}'],
        rules: vitest.configs.recommended.rules,
    },
    {
        files: ['src/services/Usage.test.ts', 'src/utils/SortUtils.ts'],
        rules: {
            'security/detect-object-injection': 'off',
        },
    },
];
