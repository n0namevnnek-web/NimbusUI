// Build with Darklua 0.19.0. Set DARKLUA to the executable if it is not on PATH.
const fs = require("fs");
const path = require("path");
const { spawnSync } = require("child_process");
const root = __dirname;
const stage = fs.mkdtempSync(path.join(root, ".build-"));
const copyOptions = { recursive: true, filter: p => path.basename(p) !== ".git" };
try {
  fs.cpSync(path.join(root, "src"), path.join(stage, "src"), copyOptions);
  fs.cpSync(path.join(root, "build"), path.join(stage, "build"), copyOptions);
  fs.copyFileSync(path.join(root, "package.json"), path.join(stage, "package.json"));
  const pkg = fs.readFileSync(path.join(root, "package.json"), "utf8");
  fs.writeFileSync(path.join(stage, "build", "package.lua"), "return [[\n" + pkg + "\n]]\n");
  for (const [variant, output] of [["lite", "NimbusUI.lua"], ["full", "NimbusUI.full.lua"]]) {
    if (variant === "full") {
      fs.copyFileSync(path.join(stage, "src/Icons/LocalPacks.full.lua"), path.join(stage, "src/Icons/LocalPacks.lua"));
    }
    const target = path.join(stage, output);
    const run = spawnSync(process.env.DARKLUA || "darklua", [
      "process", path.join(stage, "src/Init.lua"), target,
      "--config", path.join(stage, "build/darklua.dev.config.json"),
    ], { stdio: "inherit" });
    if (run.error || run.status !== 0) throw run.error || Error("Darklua failed");
    const header = "-- NimbusUI fork of WindUI by Footagesus (MIT).\n-- See LICENSE and README.md.\n";
    fs.writeFileSync(path.join(root, output), header + fs.readFileSync(target, "utf8"));
  }
} finally {
  if (path.dirname(stage) !== root || !path.basename(stage).startsWith(".build-")) {
    throw Error("Unexpected build directory");
  }
  fs.rmSync(stage, { recursive: true, force: true });
}
