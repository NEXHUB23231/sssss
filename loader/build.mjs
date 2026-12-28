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
mkdirSync(new URL("../public/ui/", import.meta.url), { recursive: true });
const news = (hub) => part("news").replace("__HUB__", hub);
const premium = part("premium") + "\n" + part("events").replace("-- OnVote(number", () => news("NexusHubWindow") + "\n-- OnVote(number") + "\n" + part("premiumbridge") + "\n" + part("bridge");
for (const [name, lua] of Object.entries({ menu, premium, keywindow: part("keywindow"), premiere: part("premiere"), update: part("update"), admin: part("admin").replace("--[[NEWS]]", () => news("NexusAdminWindow")) + "\n" + part("adminstart") })) writeFileSync(new URL(`../public/ui/${name}.lua`, import.meta.url), lua + "\n");
// sent by the API, only with a working Premium key
writeFileSync(new URL("../supabase/functions/api/premium.ts", import.meta.url),
  `// Generated from loader/ui/extras.lua by "npm run loader". Do not edit here.\nexport const PREMIUM = ${JSON.stringify(obfuscate(part("extras")))};\n`);
console.log(`public/ui written (menu ${menu.length}, key window ${part("keywindow").length})`);
