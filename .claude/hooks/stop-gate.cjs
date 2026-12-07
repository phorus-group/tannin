"use strict"

const { execFileSync, spawnSync } = require("child_process")
const fs = require("fs")
const path = require("path")

const COMMANDS = {
  ".github": [["actionlint"]],
  app: [],
  "engine-build": [
    ["bash", "-c", "shellcheck -x -P engine-build/scripts engine-build/scripts/*.sh"],
    ["jq", "-e", ".", "engine-build/pins.json"],
  ],
  compatdb: [["cargo", "test", "--locked", "--manifest-path", "compatdb/Cargo.toml"]],
  "compat-data": [],
  tests: [],
}

const DEPENDS_ON = {
  "engine-build": ["compatdb"],
  "compat-data": ["app"],
  app: ["compat-data"],
}

const readInput = () => {
  try {
    return JSON.parse(fs.readFileSync(0, "utf8") || "{}")
  } catch {
    return {}
  }
}

const changedPaths = (root) =>
  execFileSync("git", ["status", "--porcelain", "--untracked-files=all"], { cwd: root, encoding: "utf8" })
    .split("\n")
    .filter(Boolean)
    .map((line) => line.slice(3).split(" -> ").pop())

const foldersToRun = (paths) => {
  const changed = new Set(paths.map((p) => p.split("/")[0]).filter((top) => top in COMMANDS))
  Object.entries(DEPENDS_ON).forEach(([folder, deps]) => {
    if (deps.some((dep) => changed.has(dep))) changed.add(folder)
  })
  return [...changed]
}

const run = (root, argv) => {
  const result = spawnSync(argv[0], argv.slice(1), { cwd: root, encoding: "utf8" })
  if (result.error) return `${argv.join(" ")} could not start: ${result.error.message}`
  if (result.status === 0) return null
  const output = `${result.stdout}${result.stderr}`.trim().split("\n").slice(-40).join("\n")
  return `${argv.join(" ")} exited with ${result.status}\n${output}`
}

const main = () => {
  const input = readInput()
  const root = process.env.CLAUDE_PROJECT_DIR || process.cwd()
  if (!fs.existsSync(path.join(root, ".git"))) return
  const failures = foldersToRun(changedPaths(root))
    .flatMap((folder) => COMMANDS[folder])
    .map((argv) => run(root, argv))
    .filter(Boolean)
  if (!failures.length) return
  const reason = `Checks failed for the changed folders:\n\n${failures.join("\n\n")}`
  const output = input.stop_hook_active ? { systemMessage: reason } : { decision: "block", reason }
  process.stdout.write(JSON.stringify(output))
}

main()
