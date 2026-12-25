// Obfuscates loader/loader.lua and writes it into the Edge Function.
// Run `npm run loader` after editing loader.lua, then redeploy the function.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { obfuscate } from "./obfuscate.mjs";
const src = readFileSync(new URL("./loader.lua", import.meta.url), "utf8");
const lua = process.argv.includes("--raw") ? src : obfuscate(src);
writeFileSync(new URL("../supabase/functions/api/loader.ts", import.meta.url),
  `// Generated from loader/loader.lua by "npm run loader". Do not edit here.\nexport const LOADER = ${JSON.stringify(lua)};\n`);
console.log(`loader.ts written (${lua.length} chars${process.argv.includes("--raw") ? ", raw" : ", obfuscated"})`);

// NEXUSHUB UI: the menu (with the bridge for scriptnow scripts) and the key window
const part = (name) => readFileSync(new URL(`./ui/${name}.lua`, import.meta.url), "utf8").trimEnd();
const menu = part("menu").replace(/return UI$/, "") + part("bridge");
writeFileSync(new URL("../supabase/functions/api/ui.ts", import.meta.url),
  `// Generated from loader/ui by "npm run loader". Do not edit here.\nexport const UI: Record<string, string> = ${JSON.stringify({ menu, keywindow: part("keywindow") })};\n`);
mkdirSync(new URL("../public/ui/", import.meta.url), { recursive: true });
for (const [name, lua] of Object.entries({ menu, keywindow: part("keywindow") })) writeFileSync(new URL(`../public/ui/${name}.lua`, import.meta.url), lua + "\n");
console.log(`ui.ts written (menu ${menu.length}, key window ${part("keywindow").length})`);
