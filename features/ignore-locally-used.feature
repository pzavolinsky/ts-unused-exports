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

Scenario: ignoreLocallyUsed works with class and object members
  Given file "exports.ts" is
    """
    export const a = 1;
    export const b = 2;
    export const c = 3;
    export const d = "d";
    export const e = 5;
    export const m = 6;
    export class C {
    p = a;
    constructor() { console.log(b); }
    m() { return c; }
    }
    export const o = { [d]: 1, get g() { return e; } };
    """
  And file "import.ts" is import { C, o } from "./exports";
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 1
  And the CLI result at stdout contains "exports.ts: m"

Scenario: ignoreLocallyUsed works with parameters and destructuring
  Given file "exports.ts" is
    """
    export const a = 1;
    export const b = 2;
    export interface Props { x: number }
    export const x = 3;
    export function f(p: Props, n = a) {
    const { x: y = b } = p;
    return y + n;
    }
    """
  And file "import.ts" is import { f } from "./exports";
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 1
  And the CLI result at stdout contains "exports.ts: x"

Scenario: ignoreLocallyUsed works with types
  Given file "exports.ts" is
    """
    import * as other from "./other";
    export type A = string;
    export type B = number;
    export const c = 1;
    export type D = boolean;
    export type T = 1;
    export type All = A[] | { b: B } | typeof c | [D] | other.T;
    """
  And file "other.ts" is export type T = 2;
  And file "import.ts" is import { All } from "./exports";
  When running ts-unused-exports "tsconfig.json" --ignoreLocallyUsed
  Then the CLI result at status is 1
  And the CLI result at stdout contains "exports.ts: T"

Scenario: ignoreLocallyUsed works with default export expressions
  Given file "exports.ts" is
    """
    export const a = 1;
    export const b = 2;
    export const c = 3;
    export const d = 4;
    const wrap = (x: number) => (y: object) => [x, y];
    export default wrap(a)({ b, f: () => c });
    """
  And file "name.ts" is
    """
    export const e = 5;
    export default e;
    """
  And file "import.ts" is
    """
    import x from "./exports";
    import y from "./name";
    """
  When analyzing "tsconfig.json" with files ["--ignoreLocallyUsed"]
  Then the result is { "unusedExports": { "exports.ts": ["d"], "name.ts": ["e"] } }

Scenario: ignoreLocallyUsed does not report exports inside namespaces and declared modules
  Given file "exports.ts" is
    """
    export namespace N {
    export const q = 1;
    export namespace Inner { export const r = 2; }
    }
    namespace M { export const s = 3; }
    declare module "foo" { export const t: number; }
    export const unused = M.s;
    """
  And file "import.ts" is import { N } from "./exports";
  When analyzing "tsconfig.json" with files ["--ignoreLocallyUsed"]
  Then the result is { "unusedExports": { "exports.ts": ["unused"] } }

Scenario: ignoreLocallyUsed with searchNamespaces still reports unused exports inside namespaces
  Given file "exports.ts" is
    """
    export namespace N { export const q = 1; }
    declare module "foo" { export const t: number; }
    """
  And file "import.ts" is import { N } from "./exports";
  When analyzing "tsconfig.json" with files ["--ignoreLocallyUsed", "--searchNamespaces"]
  Then the result is { "unusedExports": { "exports.ts": ["N.q"] } }
