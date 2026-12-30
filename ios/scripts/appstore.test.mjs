// node --test ios/scripts/*.test.mjs     plays the submission against a pretended App Store Connect: nothing is sent
import assert from "node:assert/strict";
import { generateKeyPairSync } from "node:crypto";
import { readFileSync, readdirSync } from "node:fs";
import { beforeEach, test } from "node:test";
import { look, submit } from "./appstore.mjs";

process.env.KEY = generateKeyPairSync("ec", { namedCurve: "P-256" }).privateKey.export({ type: "pkcs8", format: "pem" });
const LOCALES = readdirSync(new URL("../../store/appstore/", import.meta.url), { withFileTypes: true })
  .filter((one) => one.isDirectory() && one.name !== "images").map((one) => one.name);

let versions, attached, left, items, locales, news, sent;
const version = (versionString, appVersionState) => ({ id: versionString, attributes: { versionString, appVersionState, copyright: "2026 BastLast" } });

beforeEach(() => {
  versions = [version("1.0.0", "READY_FOR_DISTRIBUTION")];
  [attached, left, items, locales, news, sent] = ["15", [], [], LOCALES, null, []];
  globalThis.fetch = async (url, { method, body }) => {
    const path = new URL(url).pathname.replace("/v1/", ""), data = body && JSON.parse(body).data;
    if (method !== "GET") sent.push({ method, path, data });
    const answers = [
      [/^apps$/, () => [{ id: "app", attributes: { bundleId: "com.bastlast.progressbar" } }]],
      [/^apps\/app\/appStoreVersions$/, () => versions],
      [/^appStoreVersions\/[^/]+\/build$/, () => ({ id: "b", attributes: { version: attached } })],
      [/^builds$/, () => [{ id: "build", attributes: { processingState: "VALID" } }]],
      [/appStoreVersionLocalizations$/, () => locales.map((locale) => ({ id: locale, attributes: { locale, whatsNew: locale === "fr-FR" ? news : null } }))],
      [/appStoreReviewDetail$/, () => ({ id: "review" })],
      [/^apps\/app\/reviewSubmissions$/, () => left],
      [/\/items$/, () => items],
      [/./, () => ({ id: data?.id ?? "new" })],
    ];
    assert.ok(method !== "GET" || answers.slice(0, -1).some(([like]) => like.test(path)), `unexpected question: ${path}`);
    return new Response(JSON.stringify({ data: answers.find(([like]) => like.test(path))[1]() }));
  };
});
const paths = () => sent.map(({ method, path }) => `${method} ${path}`);

test("a new version is made, told in every language, and submitted last", async () => {
  await submit("2.5.0", "16");
  assert.deepEqual(sent[0].data.attributes, { platform: "IOS", versionString: "2.5.0", copyright: "2026 BastLast", releaseType: "MANUAL" });
  assert.equal(sent[0].data.relationships.build.data.id, "build");
  const told = sent.filter(({ data }) => data.type === "appStoreVersionLocalizations");
  assert.equal(told.length, LOCALES.length);
  for (const { data } of told) assert.ok(Object.values(data.attributes).every(Boolean) && data.attributes.whatsNew);
  assert.deepEqual(paths().slice(-3), ["POST reviewSubmissions", "POST reviewSubmissionItems", "PATCH reviewSubmissions/new"]);
  assert.deepEqual(sent.at(-1).data.attributes, { submitted: true });
});

test("what stopped halfway is taken up again", async () => {
  versions.unshift(version("2.5.0", "PREPARE_FOR_SUBMISSION"));
  [left, items] = [[{ id: "left" }], [{ id: "item" }]];
  await submit("2.5.0", "16");
  assert.equal(paths()[0], "PATCH appStoreVersions/2.5.0");
  assert.ok(!paths().some((one) => one.startsWith("POST")));
  assert.equal(paths().at(-1), "PATCH reviewSubmissions/left");
});

test("a build with Apple already is not sent twice", async () => {
  versions.unshift(version("2.4.0", "WAITING_FOR_REVIEW"));
  assert.match(await submit("2.4.0", "15"), /already/);
  assert.deepEqual(sent, []);
});

for (const [why, state, name, number] of [
  ["another build is with Apple", "WAITING_FOR_REVIEW", "2.4.0", "16"],
  ["the version before is with Apple", "IN_REVIEW", "2.5.0", "16"],
  ["the version before waits to be released", "PENDING_DEVELOPER_RELEASE", "2.5.0", "16"],
  ["Apple refused and wants an answer", "REJECTED", "2.4.0", "16"],
  ["the version is out", "READY_FOR_DISTRIBUTION", "2.4.0", "16"],
]) test(`nothing is touched when ${why}`, async () => {
  versions.unshift(version("2.4.0", state));
  await assert.rejects(submit(name, number), /2\.4\.0 is/);
  assert.deepEqual(sent, []);
});

test("nothing is touched when the news are those of the version before", async () => {
  news = readFileSync(new URL("../../store/appstore/fr-FR/whatsnew.txt", import.meta.url), "utf8");
  await assert.rejects(submit("2.5.0", "16"), /still tells the news of 1\.0\.0/);
  assert.deepEqual(sent, []);
});

test("a language missing on either side stops it before the review", async () => {
  locales = LOCALES.slice(1);
  await assert.rejects(submit("2.5.0", "16"), /languages/);
  assert.deepEqual(paths(), ["POST appStoreVersions"]);
});

test("looking changes nothing", async () => {
  assert.match(await look("2.5.0", "16"), /a new version/);
  assert.deepEqual(sent, []);
});
