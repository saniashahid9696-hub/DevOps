import js from "@eslint/js";

export default [
    {
        ignores: ["node_modules/**"],
    },
    {
        files: ["**/*.js"],
        ...js.configs.recommended,
        languageOptions: {
            ecmaVersion: "latest",
            sourceType: "commonjs",
            globals: {
                console: "readonly",
                process: "readonly",
                require: "readonly",
                module: "writable",
                __dirname: "readonly",
                __filename: "readonly",
            },
        },
    },
    {
        files: ["tests/**/*.js"],
        languageOptions: {
            globals: {
                describe: "readonly",
                afterEach: "readonly",
                test: "readonly",
                expect: "readonly",
                jest: "readonly",
            },
        },
    },
];