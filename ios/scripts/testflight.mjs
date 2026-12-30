#!/usr/bin/env node
// Tells the testers what is new in a build, once Apple has processed it.
//
//   ios/scripts/testflight.mjs tell 12 < notes.md
//   ios/scripts/testflight.mjs hello            only checks that Apple lets us in, and changes nothing
//
// Signs in with KEY (the text of the .p8), KEY_ID and ISSUER, from the environment.
import { readFileSync } from "node:fs";
import { app, ask, processed } from "./apple.mjs";

async function hello() {
  const [last] = await ask("GET", `builds?filter[app]=${await app()}&sort=-uploadedDate&limit=1`);
  console.log(`last build on TestFlight: ${last?.attributes.version} (${last?.attributes.processingState})`);
}

async function tell(number) {
  const whatsNew = readFileSync(0, "utf8").trim();
  if (!whatsNew || whatsNew.length > 4000) throw new Error(`${whatsNew.length} characters of news, from 1 to 4000 wanted`);
  const build = await processed(number);
  const known = await ask("GET", `builds/${build}/betaBuildLocalizations?limit=50`);
  // A language left empty would show nothing to its testers
  for (const { id } of known) await ask("PATCH", `betaBuildLocalizations/${id}`, { type: "betaBuildLocalizations", id, attributes: { whatsNew } });
  if (!known.some((one) => one.attributes.locale === "en-US")) {
    const relationships = { build: { data: { type: "builds", id: build } } };
    await ask("POST", "betaBuildLocalizations", { type: "betaBuildLocalizations", attributes: { locale: "en-US", whatsNew }, relationships });
  }
  console.log(`the testers know what is new in build ${number}`);
}

const [order, number] = process.argv.slice(2);
if (order === "hello") await hello();
else if (order === "tell" && /^\d+$/.test(number)) await tell(number);
else throw new Error("tell <build> or hello");
