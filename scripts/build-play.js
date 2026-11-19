const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const root = path.resolve(__dirname, '..');
const gradleFile = path.join(root, 'android', 'app', 'build.gradle.kts');
const pubspecFile = path.join(root, 'pubspec.yaml');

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
  return options.capture ? result.stdout.trim() : '';
}

function requireFile(relativePath) {
  if (!fs.existsSync(path.join(root, relativePath))) {
    throw new Error(`Required local release file is missing: ${relativePath}`);
  }
}

function main() {
  requireFile('.env.json');
  requireFile(path.join('android', 'app', 'google-services.json'));
  requireFile(path.join('android', 'key.properties'));

  const targetChanges = run('git', [
    'status',
    '--porcelain',
    '--',
    'pubspec.yaml',
    'android/app/build.gradle.kts',
  ], { capture: true });
  if (targetChanges) {
    throw new Error(
      'Commit or stash changes to pubspec.yaml and android/app/build.gradle.kts before running this command.',
    );
  }

  const pubspec = fs.readFileSync(pubspecFile, 'utf8');
  const versionMatch = pubspec.match(
    /^version:[ \t]*(\d+)\.(\d+)\.(\d+)\+(\d+)[ \t]*(\r?)$/m,
  );
  if (!versionMatch) {
    throw new Error('Could not parse the version in pubspec.yaml.');
  }

  const gradle = fs.readFileSync(gradleFile, 'utf8');
  if (!/signingConfig\s*=\s*signingConfigs\.getByName\("release"\)/.test(gradle)) {
    throw new Error(
      'Release signing is not configured in android/app/build.gradle.kts; refusing to build.',
    );
  }

  const [, major, minor, patch, buildCode, carriageReturn] = versionMatch;
  const nextVersion = `version: ${major}.${minor}.${Number(patch) + 1}+${Number(buildCode) + 1}${carriageReturn}`;
  const updatedPubspec = pubspec.replace(versionMatch[0], nextVersion);
  fs.writeFileSync(pubspecFile, updatedPubspec, 'utf8');
  console.log(`Updated pubspec.yaml to ${major}.${minor}.${Number(patch) + 1}+${Number(buildCode) + 1}.`);

  run('flutter', [
    'build',
    'appbundle',
    '--release',
    '--dart-define-from-file=.env.json',
  ], { shell: process.platform === 'win32' });

  requireFile(path.join('build', 'app', 'outputs', 'bundle', 'release', 'app-release.aab'));
  try {
    run('git', [
      'commit',
      '--only',
      '-m',
      'chore: build version update',
      '-m',
      'Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>',
      '--',
      'pubspec.yaml',
    ]);
  } catch (error) {
    throw new Error(
      `The AAB was built, but committing the version change failed. Commit only pubspec.yaml after resolving the Git issue. ${error.message}`,
    );
  }
}

try {
  main();
} catch (error) {
  console.error(`Play build failed: ${error.message}`);
  process.exitCode = 1;
}
