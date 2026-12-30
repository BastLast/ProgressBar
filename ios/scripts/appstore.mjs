#!/usr/bin/env node
// Asks Apple to review a build already on TestFlight, for the App Store, with the texts of store/appstore.
//
//   ios/scripts/appstore.mjs look ios-v2.5.0-16      only tells what submitting it would do, and changes nothing
//   ios/scripts/appstore.mjs submit ios-v2.5.0-16
//
// Once approved, the version waits: letting players have it is done by hand, in App Store Connect.
// The name, the subtitle and the pictures are changed there too. Signs in as apple.mjs tells.
import { readFileSync, readdirSync, realpathSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { app, ask, processed } from "./apple.mjs";

const STORE = new URL("../../store/appstore/", import.meta.url);
const TEXTS = { description: "description", keywords: "keywords", promotionalText: "promo", whatsNew: "whatsnew" };
const EDITABLE = ["PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED"];
const OUT = ["READY_FOR_DISTRIBUTION", "REPLACED_WITH_NEW_VERSION"];
const REVIEWED = ["WAITING_FOR_REVIEW", "IN_REVIEW"];

const read = (file) => readFileSync(new URL(file, STORE), "utf8").trim();
const link = (type, id) => ({ data: { type, id } });
const stateOf = (version) => version.attributes.appVersionState;

/** What there is to do for a version, or an error that tells why it cannot be done. Changes nothing. */
async function plan(id, name, number) {
  const versions = await ask("GET", `apps/${id}/appStoreVersions?filter[platform]=IOS&limit=20`);
  const same = versions.find((one) => one.attributes.versionString === name);
  if (same && OUT.includes(stateOf(same))) throw new Error(`${name} is out already: a new build needs a new version`);
  // Apple takes one version at a time
  const open = versions.find((one) => !OUT.includes(stateOf(one)));
  if (open && open === same && REVIEWED.includes(stateOf(open))) {
    const build = await ask("GET", `appStoreVersions/${open.id}/build`);
    if (build?.attributes.version === number) return { done: true };
  }
  if (open && !EDITABLE.includes(stateOf(open))) {
    throw new Error(`${open.attributes.versionString} is ${stateOf(open)}: settle it in App Store Connect, then run this again`);
  }
  const before = versions.find((one) => one !== open);
  const told = before ? await ask("GET", `appStoreVersions/${before.id}/appStoreVersionLocalizations?limit=50`) : [];
  const old = told.filter(({ attributes }) => attributes.whatsNew?.trim() === read(`${attributes.locale}/${TEXTS.whatsNew}.txt`));
  if (old.length) throw new Error(`store/appstore/*/whatsnew.txt still tells the news of ${before.attributes.versionString}`);
  return { open, copyright: (open ?? before)?.attributes.copyright };
}

/** The texts of each language Apple shows, all read before anything is changed. */
async function textsOf(version) {
  const shown = await ask("GET", `appStoreVersions/${version}/appStoreVersionLocalizations?limit=50`);
  const ours = readdirSync(STORE, { withFileTypes: true }).filter((one) => one.isDirectory() && one.name !== "images").map((one) => one.name);
  const locales = shown.map((one) => one.attributes.locale);
  const odd = [...ours.filter((one) => !locales.includes(one)), ...locales.filter((one) => !ours.includes(one))];
  if (odd.length) throw new Error(`these languages are not both here and in App Store Connect: ${odd.join(", ")}`);
  return shown.map(({ id, attributes }) => ({
    type: "appStoreVersionLocalizations", id,
    attributes: Object.fromEntries(Object.entries(TEXTS).map(([field, file]) => [field, read(`${attributes.locale}/${file}.txt`)])),
  }));
}

export async function look(name, number) {
  const { done, open } = await plan(await app(), name, number);
  if (done) return `build ${number} of ${name} is with Apple already`;
  return `build ${number} would be submitted as ${name}, ${open ? `in the version ${open.attributes.versionString} being prepared` : "a new version"}`;
}

export async function submit(name, number) {
  const id = await app();
  const { done, open, copyright } = await plan(id, name, number);
  if (done) return `build ${number} of ${name} is with Apple already`;
  const build = await processed(number);
  const attributes = { versionString: name, copyright, releaseType: "MANUAL" };
  const version = open
    ? await ask("PATCH", `appStoreVersions/${open.id}`, { type: "appStoreVersions", id: open.id, attributes, relationships: { build: link("builds", build) } })
    : await ask("POST", "appStoreVersions", {
        type: "appStoreVersions", attributes: { platform: "IOS", ...attributes },
        relationships: { app: link("apps", id), build: link("builds", build) },
      });
  for (const texts of await textsOf(version.id)) await ask("PATCH", `appStoreVersionLocalizations/${texts.id}`, texts);
  const review = await ask("GET", `appStoreVersions/${version.id}/appStoreReviewDetail`);
  if (!review) throw new Error("App Store Connect has nobody for Apple to call: fill the review information there");
  await ask("PATCH", `appStoreReviewDetails/${review.id}`, { type: "appStoreReviewDetails", id: review.id, attributes: { notes: read("review-notes.txt") } });

  // One may be left from a time this stopped halfway
  const [left] = await ask("GET", `apps/${id}/reviewSubmissions?filter[platform]=IOS&filter[state]=READY_FOR_REVIEW`);
  const submission = left ?? await ask("POST", "reviewSubmissions", { type: "reviewSubmissions", attributes: { platform: "IOS" }, relationships: { app: link("apps", id) } });
  if (!left || !(await ask("GET", `reviewSubmissions/${left.id}/items`)).length) {
    const relationships = { reviewSubmission: link("reviewSubmissions", submission.id), appStoreVersion: link("appStoreVersions", version.id) };
    await ask("POST", "reviewSubmissionItems", { type: "reviewSubmissionItems", relationships });
  }
  await ask("PATCH", `reviewSubmissions/${submission.id}`, { type: "reviewSubmissions", id: submission.id, attributes: { submitted: true } });
  return `build ${number} waits for Apple's review as ${name}. Once approved, release it by hand in App Store Connect`;
}

if (process.argv[1] && realpathSync(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const [order, tag] = process.argv.slice(2);
  const [, name, number] = /^ios-v([\d.]+)-(\d+)$/.exec(tag ?? "") ?? [];
  if (!name || !["look", "submit"].includes(order)) throw new Error("look <tag> or submit <tag>, such as ios-v2.5.0-16");
  // Looking never fails for what Apple is busy with: only for not being let in
  if (order === "submit") console.log(await submit(name, number));
  else console.log(await look(name, number).catch((why) => { if (/: 40[13] /.test(why.message)) throw why; return `would not be submitted: ${why.message}`; }));
}
