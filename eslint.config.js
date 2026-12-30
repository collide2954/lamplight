// SPDX-License-Identifier: GPL-3.0-or-later
// The lint of the GNOME Shell extension. The tools are pinned in tools/eslint/package-lock.json.
import js from './tools/eslint/node_modules/@eslint/js/src/index.js';
import globals from './tools/eslint/node_modules/globals/index.js';

export default [
    js.configs.recommended,
    {
        files: ['extension/**/*.js'],
        languageOptions: {
            ecmaVersion: 2024,
            sourceType: 'module',
            globals: {...globals.es2024, global: 'readonly', console: 'readonly'},
        },
        rules: {
            'no-unused-vars': ['error', {argsIgnorePattern: '^_|^item$|^connection$'}],
            'prefer-const': 'error',
            'no-var': 'error',
            'eqeqeq': 'error',
        },
    },
];
