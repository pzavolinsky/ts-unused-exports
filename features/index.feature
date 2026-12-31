Feature: directory indices

Scenario: Import re-exported namespaces through a sibling directory
  Given file "interfaces/first.ts" is export const x = 1;
  And file "interfaces/second.ts" is export const y = 2;
  And file "interfaces/index.ts" is
    """
    import * as first from './first';
    import * as second from './second';
    export { first, second };
    export const unused = 3;
    """
  And file "code/main.ts" is import { first, second } from '../interfaces';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": { "interfaces/index.ts": ["unused"] } }

Scenario: A file and a directory index with the same stem have distinct exports
  Given file "tools.ts" is export const value = 1;
  And file "tools/index.ts" is export const value = 2;
  And file "app.ts" is import { value } from './tools';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": { "tools/index.ts": ["value"] } }

Scenario: Import the index with an explicit TypeScript extension
  Given file "tools/index.ts" is export const x = 1;
  And file "app.ts" is import { x } from './tools/index.ts';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import a directory index through a path alias
  Given file "tsconfig.json" is
    """
    {
      "compilerOptions": {
        "baseUrl": ".",
        "paths": { "@tools": ["src/tools/index"] }
      }
    }
    """
  And file "src/tools/index.ts" is export const x = 1;
  And file "src/app.ts" is import { x } from '@tools';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import '.'
  Given file "index.ts" is export const a = 1;
  And file "a.ts" is import { a } from '.';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import '.' TSX
  Given file "index.tsx" is export const a = 1;
  And file "a.ts" is import { a } from '.';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import './index'
  Given file "index.ts" is export const a = 1;
  And file "a.ts" is import { a } from './index';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import './index.js'
  Given file "index.ts" is export const a = 1;
  And file "a.ts" is import { a } from './index.js';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import './index.mjs'
  Given file "index.mts" is export const a = 1;
  And file "a.ts" is import { a } from './index.mjs';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import './index.cjs'
  Given file "index.cts" is export const a = 1;
  And file "a.ts" is import { a } from './index.cjs';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import './index' TSX
  Given file "index.tsx" is export const a = 1;
  And file "a.ts" is import { a } from './index';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import directory index
  Given file "stuff/index.ts" is export const a = 1;
  And file "a.ts" is import { a } from './stuff';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import directory index TSX
  Given file "stuff/index.tsx" is export const a = 1;
  And file "a.ts" is import { a } from './stuff';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import '.' in subdir
  Given file "stuff/index.ts" is export const a = 1;
  And file "stuff/a.ts" is import { a } from '.';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import '.' in subdir TSX'
  Given file "stuff/index.tsx" is export const a = 1;
  And file "stuff/a.ts" is import { a } from '.';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import './stuff/index'
  Given file "stuff/index.ts" is export const a = 1;
  And file "stuff/a.ts" is import { a } from './index';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Import './stuff/index' TSX
  Given file "stuff/index.tsx" is export const a = 1;
  And file "stuff/a.ts" is import { a } from './index';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }
