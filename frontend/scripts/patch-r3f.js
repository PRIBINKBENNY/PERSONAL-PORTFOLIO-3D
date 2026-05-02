#!/usr/bin/env node
/**
 * Patches @react-three/fiber's pierced-property resolver to ignore JSX props
 * that begin with "x-" or "data-".
 *
 * Why: Some dev tooling (Babel plugins, visual editors) injects metadata
 * props like `x-file-name`, `x-line-number`, `x-component` onto every JSX
 * element. React-DOM treats them as harmless data attributes, but R3F's
 * applyProps walks dashed paths and crashes with:
 *   "R3F: Cannot set 'x-line-number'. Ensure it is an object before setting..."
 *
 * This script is idempotent and a no-op when the patch is already applied or
 * when the target files are not present (e.g. on production hosts that don't
 * inject those debug props in the first place).
 */
const fs = require('fs');
const path = require('path');

const dir = path.join(
  __dirname,
  '..',
  'node_modules',
  '@react-three',
  'fiber',
  'dist'
);

if (!fs.existsSync(dir)) {
  // R3F isn't installed (yet) — nothing to do.
  process.exit(0);
}

const pattern = /^events-[A-Za-z0-9]+\.(esm|cjs\.dev|cjs\.prod)\.js$/;
const files = fs.readdirSync(dir).filter((f) => pattern.test(f));

let patchedCount = 0;
for (const file of files) {
  const p = path.join(dir, file);
  const original = fs.readFileSync(p, 'utf8');

  if (original.includes('startsWith("x-")')) {
    continue; // already patched
  }

  const next = original.replace(
    /RESERVED_PROPS\.includes\(prop\)/g,
    '(RESERVED_PROPS.includes(prop) || prop.startsWith("x-") || prop.startsWith("data-"))'
  );

  if (next !== original) {
    fs.writeFileSync(p, next);
    patchedCount++;
    console.log('[patch-r3f] patched', file);
  }
}

if (patchedCount === 0) {
  console.log('[patch-r3f] nothing to patch (already applied or not needed)');
} else {
  console.log(`[patch-r3f] done — ${patchedCount} file(s) patched`);
}
