import * as ts from 'typescript';

import analyze, { Analysis } from './analyzer';
import { dirname, resolve } from 'path';

import { TsConfig } from './types';
import { extractOptionsFromFiles } from './argsParser';
import parseFiles from './parser';

// "Unknown compiler option '{0}'." and "... Did you mean '{1}'?"
const UNKNOWN_COMPILER_OPTION_CODES = [5023, 5025];

const parseTsConfig = (tsconfigPath: string): TsConfig => {
  const basePath = resolve(dirname(tsconfigPath));
  tsconfigPath = resolve(tsconfigPath);

  try {
    const configFileName = ts.findConfigFile(
      basePath,
      ts.sys.fileExists,
      tsconfigPath,
    );
    if (!configFileName) throw `Couldn't find ${tsconfigPath}`;

    const configFile = ts.readConfigFile(configFileName, ts.sys.readFile);

    const result = ts.parseJsonConfigFileContent(
      configFile.config,
      ts.sys,
      basePath,
      undefined,
      tsconfigPath,
    );
    // Ignore compiler options this TypeScript version does not know (for
    // example ignoreDeprecations with TypeScript 4): we only read baseUrl,
    // paths and the file list.
    const errors = result.errors.filter(
      (e) => !UNKNOWN_COMPILER_OPTION_CODES.includes(e.code),
    );
    if (errors.length) throw errors;

    // We now use absolute paths to avoid ambiguity and to be able to delegate baseUrl resolving to TypeScript.
    // A consequence is, we cannot fall back to '.' so instead the fallback is the tsconfig dir:
    // (I think this only occurs with unit tests!)
    return {
      baseUrl: result.options.baseUrl || basePath,
      paths: result.options.paths,
      files: result.fileNames,
    };
  } catch (e) {
    throw `
    Cannot parse '${tsconfigPath}'.

    ${JSON.stringify(e)}
  `;
  }
};

const loadTsConfig = (
  tsconfigPath: string,
  explicitFiles?: string[],
): TsConfig => {
  const { baseUrl, files, paths } = parseTsConfig(tsconfigPath);

  return { baseUrl, paths, files: explicitFiles || files };
};

export const analyzeTsConfig = (
  tsconfigPath: string,
  files?: string[],
): Analysis => {
  const args = extractOptionsFromFiles(files);
  const tsConfig = loadTsConfig(tsconfigPath, args.tsFiles);

  const options = {
    ...args.options,
    baseUrl: tsConfig.baseUrl,
  };
  return analyze(parseFiles(tsConfig, args.options), options);
};
