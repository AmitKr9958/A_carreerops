import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync, mkdirSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';

const delimiter = process.platform === 'win32' ? ';' : ':';
const ROOT = process.cwd();
const toBashPath = (p) => p.replace(/\\/g, '/');
const getBash = () => process.platform === 'win32' ? 'C:/Program Files/Git/bin/bash.exe' : 'bash';

const tmp = mkdtempSync(join(tmpdir(), 'co-batch-debug-'));
const batchDir = join(tmp, 'batch');
const fakeBin = join(tmp, 'bin');
mkdirSync(batchDir, { recursive: true });
mkdirSync(join(tmp, 'reports'), { recursive: true });
mkdirSync(join(tmp, 'data'), { recursive: true });
mkdirSync(fakeBin, { recursive: true });

writeFileSync(join(batchDir, 'batch-runner.sh'), readFileSync(join(ROOT, 'batch/batch-runner.sh'), 'utf-8').replace(/\r\n/g, '\n'));
writeFileSync(join(tmp, 'merge-tracker.mjs'), 'console.log("merge fixture");\n');
writeFileSync(join(tmp, 'verify-pipeline.mjs'), 'console.log("verify fixture");\n');
writeFileSync(join(tmp, 'reserve-report-num.mjs'), 'console.log("001");\n');
writeFileSync(join(tmp, 'reconcile-pipeline.mjs'), 'console.log("reconcile fixture");\n');
writeFileSync(join(batchDir, 'batch-prompt.md'), 'URL={{URL}}\nJD={{JD_FILE}}\nREPORT={{REPORT_NUM}}\n');
writeFileSync(join(batchDir, 'batch-input.tsv'), 'id\turl\tsource\tnotes\n1\thttps://example.com/one\tfixture\t-\n');
writeFileSync(join(fakeBin, 'claude'), '#!/usr/bin/env bash\necho "You\'ve hit your session limit · resets 12:30pm (Asia/Taipei)"\nexit 1\n');
writeFileSync(join(fakeBin, 'curl'), '#!/usr/bin/env bash\nexit 1\n');

const env = { ...process.env, PATH: `${fakeBin}${delimiter}${process.env.PATH}` };
try {
  require('child_process').execFileSync('chmod', ['+x', join(fakeBin, 'claude'), join(fakeBin, 'curl')]);
} catch {}

console.log('Running batch-runner...');
const result = spawnSync(getBash(), [toBashPath(join(batchDir, 'batch-runner.sh')), '--parallel', '1', '--max-retries', '3', '--rate-limit-sleep', '0'], {
  cwd: tmp,
  env,
  stdio: ['pipe', 'pipe', 'pipe'],
  timeout: 30000,
});
console.log('Exit code:', result.status);
console.log('Stdout (last 2000 chars):', result.stdout?.slice(-2000).toString() || 'none');
console.log('Stderr (last 2000 chars):', result.stderr?.slice(-2000).toString() || 'none');
console.log('--- state file ---');
try {
  console.log(readFileSync(join(batchDir, 'batch-state.tsv'), 'utf-8'));
} catch (e) {
  console.log('No state file:', e.message);
}

rmSync(tmp, { recursive: true, force: true });