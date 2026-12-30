#!/usr/bin/env node
// Tells the testers what is new in a build, once Apple has processed it.
//
//   ios/scripts/testflight.mjs tell 12 < notes.md
//   ios/scripts/testflight.mjs hello            only checks that Apple lets us in, and changes nothing
//
// Signs in with KEY (the text of the .p8), KEY_ID and ISSUER, from the environment.
import { createPrivateKey, sign } from "node:crypto";
import { readFileSync } from "node:fs";

const BUNDLE = "com.bastlast.progressbar";
const PATIENCE_MS = 25 * 60_000;
const { KEY, KEY_ID, ISSUER } = process.env;

const base64 = (value) => Buffer.from(JSON.stringify(value)).toString("base64url");

/** Apple wants tokens of 20 minutes at most: one is made for each request. */
function token() {
  const now = Math.floor(Date.now() / 1000);
  const body = `${base64({ alg: "ES256", kid: KEY_ID, typ: "JWT" })}.${base64({ iss: ISSUER, iat: now, exp: now + 600, aud: "appstoreconnect-v1" })}`;
  return `${body}.${sign("sha256", Buffer.from(body), { key: createPrivateKey(KEY), dsaEncoding: "ieee-p1363" }).toString("base64url")}`;
}

async function ask(method, path, data) {
  const answer = await fetch(`https://api.appstoreconnect.apple.com/v1/${path}`, {
    method,
    headers: { Authorization: `Bearer ${token()}`, "Content-Type": "application/json" },
    body: data && JSON.stringify({ data }),
  });
  const text = await answer.text();
  if (!answer.ok) throw new Error(`${method} ${path.split("?")[0]}: ${answer.status} ${text.slice(0, 2000)}`);
  return text ? JSON.parse(text).data : undefined;
}

async function app() {
  const found = (await ask("GET", `apps?filter[bundleId]=${BUNDLE}`)).find((one) => one.attributes.bundleId === BUNDLE);
  if (!found) throw new Error(`this key does not see ${BUNDLE}`);
  return found.id;
}

async function hello() {
  const [last] = await ask("GET", `builds?filter[app]=${await app()}&sort=-uploadedDate&limit=1`);
  console.log(`last build on TestFlight: ${last?.attributes.version} (${last?.attributes.processingState})`);
}

async function processed(number) {
  const id = await app();
  for (const end = Date.now() + PATIENCE_MS; Date.now() < end; await new Promise((next) => setTimeout(next, 20_000))) {
    const [build] = await ask("GET", `builds?filter[app]=${id}&filter[version]=${number}&sort=-uploadedDate&limit=1`);
    const state = build?.attributes.processingState;
    if (state === "VALID") return build.id;
    if (state && state !== "PROCESSING") throw new Error(`Apple turned build ${number} down: ${state}`);
  }
  throw new Error(`Apple is still processing build ${number}`);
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
