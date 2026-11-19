const assert = require('node:assert/strict');
const test = require('node:test');
const { createChangelog } = require('./changelog');

test('groups Conventional Commit subjects and omits maintenance-only changes', () => {
  const history = [
    'feat(guide): add tutorial (#12)\0\x1e',
    'fix(stats): handle empty sets (#13)\0\x1e',
    'refactor(ui): simplify layout code\0\x1e',
    'chore: update dependencies\0\x1e',
  ].join('');

  const result = createChangelog('', '1.2.3+4', '2026-11-19', history);

  assert.match(result, /## \[1\.2\.3\+4\] - 2026-11-19/);
  assert.match(result, /### Added\n- \*\*guide:\*\* add tutorial \(#12\)/);
  assert.match(result, /### Changed\n- \*\*ui:\*\* simplify layout code/);
  assert.match(result, /### Fixed\n- \*\*stats:\*\* handle empty sets/);
  assert.doesNotMatch(result, /update dependencies/);
});

test('records breaking changes and preserves previous release entries', () => {
  const history = [
    'feat(api)!: replace endpoint\0BREAKING CHANGE: clients must migrate\x1e',
    'chore!: remove obsolete setting\0\x1e',
  ].join('');

  const result = createChangelog(
    '# Changelog\n\n## [1.2.2+3] - 2026-10-01\n\n### Added\n- Previous feature\n',
    '1.2.3+4',
    '2026-11-19',
    history,
  );

  assert.match(result, /### Breaking changes/);
  assert.match(result, /clients must migrate/);
  assert.match(result, /remove obsolete setting/);
  assert.ok(result.indexOf('1.2.3+4') < result.indexOf('1.2.2+3'));
});

test('rejects malformed commit subjects and releases with no user-facing changes', () => {
  assert.throws(
    () => createChangelog('', '1.2.3+4', '2026-11-19', 'Add feature\0\x1e'),
    /does not follow Conventional Commits/,
  );
  assert.throws(
    () => createChangelog('', '1.2.3+4', '2026-11-19', 'chore: update deps\0\x1e'),
    /No user-facing Conventional Commits/,
  );
});
