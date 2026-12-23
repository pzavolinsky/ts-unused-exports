Feature: ignoreLocallyUsed option

Scenario: IgnoreLocallyUsed on
  Given file "exports.ts" is
    """
    export const a = 1;
    export const b = a + 1;
    """
  And file "import.ts" is import {b} from "./exports";
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 0

Scenario: IgnoreLocallyUsed off
  Given file "exports.ts" is
    """
    export const a = 1;
    export const b = a + 1;
    """
  And file "import.ts" is import {b} from "./exports";
  When running ts-unused-exports "tsconfig.json"
  Then the CLI result at status is 1
  And the CLI result at stdout contains "exports.ts: a"

Scenario: Used locally in a namespace
  Given file "namespace.ts" is
    """
    export const a = 1;
    namespace foo {
    const b = a + 1;
    }
    """
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 0

Scenario: ignoreLocallyUsed works with more complex file extensions
  Given file "local.test.ts" is
    """
    export const a = 1;
    const b = a + 1;
    """
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 0

Scenario: ignoreLocallyUsed works with objects
  Given file "local.test.ts" is
    """
    export const a = 1;
    export const b = 2;
    const c = {
    a
    };
    c['b'] = b;
    """
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 0

Scenario: ignoreLocallyUsed still reports exports that are not used anywhere
  Given file "exports.ts" is
    """
    export const a = 1;
    export function f() {}
    export class C {}
    export const b = 2;
    """
  And file "import.ts" is import {b} from "./exports";
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 1
  And the CLI result at stdout contains "exports.ts: a, f, C"

Scenario: ignoreLocallyUsed works with object property values
  Given file "exports.ts" is
    """
    export const a = 1;
    export const b = 2;
    export const c = 3;
    export default function f() {
    return { foo: a, ...{ b }, c: 4 };
    }
    """
  And file "import.ts" is import f from "./exports";
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 1
  And the CLI result at stdout contains "exports.ts: c"

Scenario: ignoreLocallyUsed works with JSX
  Given file "exports.tsx" is
    """
    export const a = 1;
    export const b = 2;
    export const Child = () => null;
    export const Unused = () => null;
    export default function F() {
    return <div title={b}><Child />{a}</div>;
    }
    """
  And file "import.ts" is import F from "./exports";
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 1
  And the CLI result at stdout contains "exports.tsx: Unused"
