const ignoredTypes = new Set(['build', 'chore', 'ci', 'docs', 'test']);
const sectionOrder = ['Breaking changes', 'Added', 'Changed', 'Fixed'];

function createChangelog(existing, version, date, gitHistory) {
  const entries = Object.fromEntries(sectionOrder.map((section) => [section, []]));
  const records = gitHistory.split('\x1e').map((record) => record.trim()).filter(Boolean);

  for (const record of records) {
    const separator = record.indexOf('\0');
    if (separator < 0) {
      throw new Error(`Could not parse changelog commit record: ${record}`);
    }

    const subject = record.slice(0, separator);
    const body = record.slice(separator + 1);
    const match = subject.match(
      /^([a-z][a-z0-9-]*)(?:\(([^()\r\n]+)\))?(!)?:\s+(.+)$/,
    );
    if (!match) {
      throw new Error(
        `Commit subject does not follow Conventional Commits: "${subject}"`,
      );
    }

    const [, type, scope, breakingMarker, description] = match;
    const breakingNote = body.match(/(?:^|\r?\n)BREAKING CHANGE:\s*([^\r\n]+)/);
    const isBreaking = Boolean(breakingMarker || breakingNote);
    if (ignoredTypes.has(type) && !isBreaking) {
      continue;
    }

    const section = isBreaking
      ? 'Breaking changes'
      : type === 'feat'
        ? 'Added'
        : type === 'fix'
          ? 'Fixed'
          : 'Changed';
    const scopePrefix = scope ? `**${scope}:** ` : '';
    let entry = `- ${scopePrefix}${description.trim()}`;
    if (breakingNote) {
      entry += `\n  - ${breakingNote[1].trim()}`;
    }
    entries[section].push(entry);
  }

  const renderedSections = sectionOrder
    .filter((section) => entries[section].length > 0)
    .map((section) => `### ${section}\n${entries[section].join('\n')}`)
    .join('\n\n');
  if (!renderedSections) {
    throw new Error(
      'No user-facing Conventional Commits were found since the last version update.',
    );
  }

  const previous = existing.replace(/\r\n/g, '\n').trim();
  let previousEntries = '';
  if (previous) {
    const [heading, ...lines] = previous.split('\n');
    if (heading !== '# Changelog') {
      throw new Error('CHANGELOG.md must start with "# Changelog".');
    }
    previousEntries = lines.join('\n').trim();
  }

  const release = `## [${version}] - ${date}\n\n${renderedSections}`;
  return `# Changelog\n\n${release}${previousEntries ? `\n\n${previousEntries}` : ''}\n`;
}

module.exports = { createChangelog };
