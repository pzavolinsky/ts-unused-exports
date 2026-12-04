Feature: ts-unused-exports

Scenario: Unused export const
  Given file "a.ts" is export const a = 1;
  When analyzing "tsconfig.json"
  Then the result at a.ts is ["a"]

Scenario: Unused export default
  Given file "a.ts" is export default 1;
  When analyzing "tsconfig.json"
  Then the result at a.ts is ["default"]

Scenario: Used export const
  Given file "a.ts" is export const a = 1;
  And file "b.ts" is import { a } from './a';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: One unused export const
  Given file "a.ts" is
    """
    export const a = 1;
    export const b = 1;
    """
  And file "b.ts" is import { a } from './a';
  When analyzing "tsconfig.json"
  Then the result at a.ts is ["b"]

Scenario: Unused export with multiple declarations in one statement
  Given file "a.ts" is export let a = 5, b = 6, c = 10;
  And file "b.ts" is import { b } from './a';
  When analyzing "tsconfig.json"
  Then the result at a.ts is ["a", "c"]

Scenario: Used export with multiple declarations in one statement
  Given file "a.ts" is export const a = 5, b = 6;
  And file "b.ts" is import { a, b } from './a';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Used export default
  Given file "a.ts" is export default 1;
  And file "b.ts" is import a from './a';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }

Scenario: Export { symbol } from
  Given file "a.ts" is export const a = 1;
  And file "b.ts" is export { a } from './a';
  And file "c.ts" is import { a } from './b';
  When analyzing "tsconfig.json"
  Then the result is { "unusedExports": {} }
