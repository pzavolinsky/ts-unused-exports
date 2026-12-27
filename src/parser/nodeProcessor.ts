import * as ts from 'typescript';

import { ExtraCommandLineOptions, Imports } from '../types';
import { FromWhat, STAR } from './common';
import { addDynamicImports, mayContainDynamicImports } from './dynamic';
import {
  extractExportFromImport,
  extractExportNames,
  extractExportStatement,
} from './export';

import { ENUM_NODE_KINDS } from './kinds';
import { addImportsFromNamespace } from './imports-from-namespace';
import { extractImport } from './import';
import { ignoreLocalBlacklist, namespaceBlacklist } from './blacklists';
import { removeTsFileExtension } from './util';

type NamespaceHolder = {
  namespace: string;
};

const hasModifier = (node: ts.Node, mod: ts.SyntaxKind): boolean | undefined =>
  node.modifiers && node.modifiers.filter((m) => m.kind === mod).length > 0;

// An identifier that names its parent (a declaration, a property key, a
// property access, a JSX attribute...) is not a use of a local binding,
// and neither is the key in a destructuring like `{ a: x }` or the right
// side of a qualified name like `NS.a`.
// The exception is a shorthand property like `{ a }`, which is both.
const isNameOfParent = (node: ts.Node): boolean => {
  const { parent } = node;
  if (ts.isShorthandPropertyAssignment(parent)) {
    return false;
  }
  if (ts.isBindingElement(parent) && parent.propertyName === node) {
    return true;
  }
  if (ts.isQualifiedName(parent) && parent.right === node) {
    return true;
  }
  return (parent as ts.NamedDeclaration).name === node;
};

const processExportDeclaration = (
  node: ts.Node,
  addImport: (fw: FromWhat) => string | undefined,
  addExport: (exportName: string, node: ts.Node) => void,
  exportNames: string[],
  extraOptions?: ExtraCommandLineOptions,
): void => {
  const exportDecl = node as ts.ExportDeclaration;
  if (
    (exportDecl.isTypeOnly && extraOptions?.allowUnusedTypes) ||
    (ENUM_NODE_KINDS.includes(exportDecl.kind) &&
      extraOptions?.allowUnusedEnums)
  ) {
    return;
  }
  const { moduleSpecifier } = exportDecl;
  if (moduleSpecifier === undefined) {
    extractExportStatement(exportDecl).forEach((e) => addExport(e, node));
    return;
  } else {
    const { exported, imported } = extractExportFromImport(
      exportDecl,
      moduleSpecifier,
    );
    const key = addImport(imported);
    if (key) {
      const { what } = exported;
      if (what == STAR) {
        addExport(`*:${key}`, node);
      }
      if (what != STAR) {
        if (imported.isExportStarAs) {
          addExport(`*as:${key}`, node);
        }
        what.forEach((w) => exportNames.push(w));
      }
    }
    return;
  }
};

const processExportKeyword = (
  node: ts.Node,
  path: string,
  addExport: (exportName: string, node: ts.Node) => void,
  namespace: NamespaceHolder,
  processSubNode: (subNode: ts.Node, namespace: string) => void,
  extraOptions?: ExtraCommandLineOptions,
): void => {
  if (hasModifier(node, ts.SyntaxKind.DefaultKeyword)) {
    addExport('default', node);
    return;
  }
  const decl = node as ts.DeclarationStatement;
  const names = decl.name ? [decl.name.text] : extractExportNames(path, node);

  names
    .filter((name) => !!name)
    .forEach((name) => {
      addExport(namespace.namespace + name, node);

      if (extraOptions?.searchNamespaces) {
        // performance: halves the time taken on large codebase (150k loc)
        const isNamespace = node
          .getChildren()
          .some((c) => c.kind === ts.SyntaxKind.NamespaceKeyword);

        if (isNamespace) {
          // Process the children, in case they *export* any types:
          node
            .getChildren()
            .filter((c) => c.kind === ts.SyntaxKind.Identifier)
            .forEach((c) => {
              processSubNode(c, namespace.namespace + name + '.');
            });

          namespace.namespace += name + '.';
        }
      }
    });
};

export const processNode = (
  node: ts.Node,
  path: string,
  addImport: (fw: FromWhat) => string | undefined,
  addExport: (exportName: string, node: ts.Node) => void,
  imports: Imports,
  exportNames: string[],
  extraOptions?: ExtraCommandLineOptions,
  namespace = '',
): void => {
  const { kind } = node;

  const processSubNode = (subNode: ts.Node, namespace: string): void => {
    processNode(
      subNode,
      path,
      addImport,
      addExport,
      imports,
      exportNames,
      extraOptions,
      namespace,
    );
  };

  if (kind === ts.SyntaxKind.ImportDeclaration) {
    addImport(extractImport(node as ts.ImportDeclaration));
    return;
  }

  if (kind === ts.SyntaxKind.ExportAssignment) {
    addExport('default', node);
    // With ignoreLocallyUsed, uses inside `export default f(a);` count, but
    // `export default a;` only exports `a` again, like `export { a as default }`.
    const { expression } = node as ts.ExportAssignment;
    if (extraOptions?.ignoreLocallyUsed && !ts.isIdentifier(expression)) {
      processSubNode(expression, namespace);
    }
    return;
  }

  if (kind === ts.SyntaxKind.ExportDeclaration) {
    processExportDeclaration(
      node,
      addImport,
      addExport,
      exportNames,
      extraOptions,
    );
  }

  // Searching for dynamic imports requires inspecting statements in the file,
  // so for performance should only be done when necessary.
  if (mayContainDynamicImports(node)) {
    addDynamicImports(node, addImport);
  }

  // Searching for use of types in namespace requires inspecting statements in the file,
  // so for performance should only be done when necessary.
  if (extraOptions?.searchNamespaces) {
    addImportsFromNamespace(node, imports, addImport);
  }

  if (
    extraOptions?.ignoreLocallyUsed &&
    kind === ts.SyntaxKind.Identifier &&
    !isNameOfParent(node)
  ) {
    addImport({
      from: removeTsFileExtension(node.getSourceFile().fileName),
      what: [node.getText()],
    });
  }

  // The ignoreLocallyUsed walk also reaches declarations inside namespaces and
  // `declare module` blocks. Their exports are not exports of this file, so
  // they only count when searching namespaces, which adds the prefix (`N.q`).
  if (
    hasModifier(node, ts.SyntaxKind.ExportKeyword) &&
    (namespace.length > 0 || ts.isSourceFile(node.parent))
  ) {
    const nsHolder = {
      namespace,
    };
    processExportKeyword(
      node,
      path,
      addExport,
      nsHolder,
      processSubNode,
      extraOptions,
    );
    namespace = nsHolder.namespace;
  }

  if (namespace.length > 0 || extraOptions?.ignoreLocallyUsed) {
    // In namespace: need to process children, in case they *import* any types
    // If ignoreLocallyUsed: need to iterate through whole AST to find local uses of exported variables
    const blacklist = extraOptions?.ignoreLocallyUsed
      ? ignoreLocalBlacklist
      : namespaceBlacklist;
    node
      .getChildren()
      .filter((c) => !blacklist.includes(c.kind))
      .forEach((c) => {
        processSubNode(c, namespace);
      });
  }
};
