const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const modules = path.join(root, 'node_modules');
const stubs = [
  ['kit-abilitykit', '@kit.AbilityKit'],
  ['kit-arkdata', '@kit.ArkData'],
  ['kit-perf', '@kit.PerformanceAnalysisKit']
];

function copyTree(source, target) {
  fs.mkdirSync(target, { recursive: true });
  for (const entry of fs.readdirSync(source, { withFileTypes: true })) {
    const from = path.join(source, entry.name);
    const to = path.join(target, entry.name);
    if (entry.isDirectory()) {
      copyTree(from, to);
    } else {
      fs.copyFileSync(from, to);
    }
  }
}

fs.mkdirSync(modules, { recursive: true });
for (const [source, target] of stubs) {
  const to = path.join(modules, target);
  fs.rmSync(to, { recursive: true, force: true });
  copyTree(path.join(root, 'stubs', source), to);
}
