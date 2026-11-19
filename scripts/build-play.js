const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { createChangelog } = require('./changelog');

const root = path.resolve(__dirname, '..');
const gradleFile = path.join(root, 'android', 'app', 'build.gradle.kts');
const pubspecFile = path.join(root, 'pubspec.yaml');
const changelogFile = path.join(root, 'CHANGELOG.md');

function run(command, args, options = {}) {
  const result = spawnSync(command, args, {
    cwd: root,
    encoding: 'utf8',
    stdio: options.capture ? 'pipe' : 'inherit',
    shell: options.shell || false,
  });

  if (result.error) {
    throw new Error(`Could not run "${command}": ${result.error.message}`);
  }
  if (result.status !== 0) {
    const details = result.stderr ? `\n${result.stderr.trim()}` : '';
    throw new Error(`"${command} ${args.join(' ')}" failed.${details}`);
  }
  return options.capture
    ? options.trim === false
      ? result.stdout
      : result.stdout.trim()
    : '';
}

function requireFile(relativePath) {
  if (!fs.existsSync(path.join(root, relativePath))) {
    throw new Error(`Required local release file is missing: ${relativePath}`);
  }
}

function getReleaseHistory() {
  let defaultBranchRef;
  try {
    defaultBranchRef = run('git', [
      'symbolic-ref',
      '--quiet',
      '--short',
      'refs/remotes/origin/HEAD',
    ], { capture: true });
  } catch {
    throw new Error(
      'Could not detect the origin default branch. Configure origin/HEAD before building.',
    );
  }

  if (!defaultBranchRef.startsWith('origin/')) {
    throw new Error(`Unexpected origin default branch reference: ${defaultBranchRef}`);
  }

  const defaultBranch = defaultBranchRef.slice('origin/'.length);
  const currentBranch = run('git', ['branch', '--show-current'], {
    capture: true,
  });
  if (currentBranch !== defaultBranch) {
    throw new Error(
      `Run build:play on the default branch (${defaultBranch}), not "${currentBranch || 'detached HEAD'}".`,
    );
  }

  const divergence = run('git', [
    'rev-list',
    '--left-right',
    '--count',
    `HEAD...${defaultBranchRef}`,
  ], { capture: true }).split(/\s+/).map(Number);
  if (divergence.length !== 2 || divergence.some((count) => count !== 0)) {
    throw new Error(
      `The local default branch is not in sync with ${defaultBranchRef}. Fetch and pull before building.`,
    );
  }

  const recentCommits = run('git', [
    'log',
    '--first-parent',
    '--format=%H%x09%s',
  ], { capture: true }).split(/\r?\n/);
  const releaseCommit = recentCommits
    .map((line) => line.split('\t'))
    .find(([, subject]) => subject === 'chore: build version update');
  if (!releaseCommit) {
    throw new Error(
      'Could not find a previous "chore: build version update" commit to use as the changelog baseline.',
    );
  }
  const baseline = releaseCommit[0];

  return run('git', [
    'log',
    '--first-parent',
    '--no-merges',
    '--reverse',
    '--format=%s%x00%b%x1e',
    `${baseline}..HEAD`,
  ], { capture: true, trim: false });
}

function main() {
  requireFile('.env.json');
  requireFile(path.join('android', 'app', 'google-services.json'));
  requireFile(path.join('android', 'key.properties'));

  const workingChanges = run('git', [
    'status',
    '--porcelain',
  ], { capture: true });
  if (workingChanges) {
    throw new Error(
      'Commit or stash all working-tree changes before running this command.',
    );
  }

  const pubspec = fs.readFileSync(pubspecFile, 'utf8');
  const versionMatch = pubspec.match(
    /^version:[ \t]*(\d+)\.(\d+)\.(\d+)\+(\d+)[ \t]*(\r?)$/m,
  );
  if (!versionMatch) {
    throw new Error('Could not parse the version in pubspec.yaml.');
  }

  const releaseHistory = getReleaseHistory();
  const [, major, minor, patch, buildCode, carriageReturn] = versionMatch;
  const nextVersion = `${major}.${minor}.${Number(patch) + 1}+${Number(buildCode) + 1}`;
  const releaseDate = new Date();
  const releaseDateString = [
    releaseDate.getFullYear(),
    String(releaseDate.getMonth() + 1).padStart(2, '0'),
    String(releaseDate.getDate()).padStart(2, '0'),
  ].join('-');
  const existingChangelog = fs.existsSync(changelogFile)
    ? fs.readFileSync(changelogFile, 'utf8')
    : '';
  const updatedChangelog = createChangelog(
    existingChangelog,
    nextVersion,
    releaseDateString,
    releaseHistory,
  );

  const gradle = fs.readFileSync(gradleFile, 'utf8');
  if (!/signingConfig\s*=\s*signingConfigs\.getByName\("release"\)/.test(gradle)) {
    throw new Error(
      'Release signing is not configured in android/app/build.gradle.kts; refusing to build.',
    );
  }

  const updatedPubspec = pubspec.replace(
    versionMatch[0],
    `version: ${nextVersion}${carriageReturn}`,
  );
  fs.writeFileSync(pubspecFile, updatedPubspec, 'utf8');
  console.log(`Updated pubspec.yaml to ${nextVersion}.`);

  try {
    run('flutter', [
      'build',
      'appbundle',
      '--release',
      '--dart-define-from-file=.env.json',
    ], { shell: process.platform === 'win32' });
    requireFile(path.join('build', 'app', 'outputs', 'bundle', 'release', 'app-release.aab'));
  } catch (error) {
    fs.writeFileSync(pubspecFile, pubspec, 'utf8');
    throw new Error(`Build failed; restored pubspec.yaml and did not update the changelog. ${error.message}`);
  }

  fs.writeFileSync(changelogFile, updatedChangelog, 'utf8');
  try {
    run('git', ['add', '--', 'pubspec.yaml', 'CHANGELOG.md']);
    run('git', [
      'commit',
      '--only',
      '-m',
      'chore: build version update',
      '-m',
      'Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>',
      '--',
      'pubspec.yaml',
      'CHANGELOG.md',
    ]);
  } catch (error) {
    throw new Error(
      `The AAB was built, but committing pubspec.yaml and CHANGELOG.md failed. Resolve the Git issue, then commit only those two files. ${error.message}`,
    );
  }
}

try {
  main();
} catch (error) {
  console.error(`Play build failed: ${error.message}`);
  process.exitCode = 1;
}
