// What the scripts that talk to App Store Connect share.
// Signs in with KEY (the text of the .p8), KEY_ID and ISSUER, from the environment.
import { createPrivateKey, sign } from "node:crypto";

const BUNDLE = "com.bastlast.progressbar";
const PATIENCE_MS = 25 * 60_000;

const base64 = (value) => Buffer.from(JSON.stringify(value)).toString("base64url");

/** Apple wants tokens of 20 minutes at most: one is made for each request. */
function token() {
  const { KEY, KEY_ID, ISSUER } = process.env;
  const now = Math.floor(Date.now() / 1000);
  const body = `${base64({ alg: "ES256", kid: KEY_ID, typ: "JWT" })}.${base64({ iss: ISSUER, iat: now, exp: now + 600, aud: "appstoreconnect-v1" })}`;
  return `${body}.${sign("sha256", Buffer.from(body), { key: createPrivateKey(KEY), dsaEncoding: "ieee-p1363" }).toString("base64url")}`;
}

export async function ask(method, path, data) {
  const answer = await fetch(`https://api.appstoreconnect.apple.com/v1/${path}`, {
    method,
    headers: { Authorization: `Bearer ${token()}`, "Content-Type": "application/json" },
    body: data && JSON.stringify({ data }),
  });
  const text = await answer.text();
  if (!answer.ok) throw new Error(`${method} ${path.split("?")[0]}: ${answer.status} ${text.slice(0, 2000)}`);
  return text ? JSON.parse(text).data : undefined;
}

export async function app() {
  const found = (await ask("GET", `apps?filter[bundleId]=${BUNDLE}`)).find((one) => one.attributes.bundleId === BUNDLE);
  if (!found) throw new Error(`this key does not see ${BUNDLE}`);
  return found.id;
}

/** The id of a build, once Apple has processed it. */
export async function processed(number) {
  const id = await app();
  for (const end = Date.now() + PATIENCE_MS; Date.now() < end; await new Promise((next) => setTimeout(next, 20_000))) {
    const [build] = await ask("GET", `builds?filter[app]=${id}&filter[version]=${number}&sort=-uploadedDate&limit=1`);
    const state = build?.attributes.processingState;
    if (state === "VALID") return build.id;
    if (state && state !== "PROCESSING") throw new Error(`Apple turned build ${number} down: ${state}`);
  }
  throw new Error(`Apple is still processing build ${number}`);
}
