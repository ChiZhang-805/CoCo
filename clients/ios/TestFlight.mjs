import { createPrivateKey, sign } from 'node:crypto';
import { pathToFileURL } from 'node:url';

export const identity = Object.freeze({
  appId: '6842136608',
  bundleId: 'com.chizhang.cocobot',
  teamId: 'P9N6YYZ7Y9',
});
const origin = 'https://api.appstoreconnect.apple.com';

export function token(env, now = Math.floor(Date.now() / 1000)) {
  for (const name of ['APP_STORE_CONNECT_KEY_ID', 'APP_STORE_CONNECT_ISSUER_ID', 'APP_STORE_CONNECT_PRIVATE_KEY']) {
    if (!env[name]?.trim()) throw new Error(`Missing secret: ${name}`);
  }
  const encode = value => Buffer.from(JSON.stringify(value)).toString('base64url');
  const body = `${encode({ alg: 'ES256', kid: env.APP_STORE_CONNECT_KEY_ID, typ: 'JWT' })}.${encode({
    iss: env.APP_STORE_CONNECT_ISSUER_ID, iat: now, exp: now + 600, aud: 'appstoreconnect-v1',
  })}`;
  const signature = sign('sha256', Buffer.from(body), {
    key: createPrivateKey(env.APP_STORE_CONNECT_PRIVATE_KEY), dsaEncoding: 'ieee-p1363',
  }).toString('base64url');
  return `${body}.${signature}`;
}

export function appleClient(jwt, request = fetch) {
  return async function get(path) {
    const url = new URL(path, origin);
    if (url.origin !== origin || !url.pathname.startsWith('/v1/')) {
      throw new Error('Unexpected App Store Connect pagination URL.');
    }
    const response = await request(url, {
      headers: { Authorization: `Bearer ${jwt}` }, redirect: 'error',
      signal: AbortSignal.timeout(30000),
    });
    // Do not print Apple's response body: it can contain account information.
    if (!response.ok) throw new Error(`App Store Connect request failed (HTTP ${response.status}).`);
    return response.json();
  };
}

export async function collect(get, path) {
  const rows = [];
  const visited = new Set();
  while (path) {
    if (visited.has(path)) throw new Error('Repeated pagination URL.');
    visited.add(path);
    const page = await get(path);
    if (!Array.isArray(page.data)) throw new Error('Invalid App Store Connect collection.');
    rows.push(...page.data);
    path = page.links?.next;
  }
  return rows;
}

export async function audit(get, ownerEmail, buildNumber) {
  const owner = ownerEmail?.trim().toLowerCase();
  if (!owner || !owner.includes('@')) throw new Error('Set COCO_TESTER_EMAIL to the owner account.');
  if (!/^[1-9][0-9]*$/.test(buildNumber)) throw new Error('Build number must be a positive integer.');
  const { data: app } = await get(`/v1/apps/${identity.appId}`);
  if (app?.id !== identity.appId || app.attributes?.bundleId !== identity.bundleId) {
    throw new Error('App record does not match the registered CoCo Bundle ID.');
  }
  const checkTesters = testers => {
    if (testers.some(t => t.attributes?.email?.trim().toLowerCase() !== owner)) {
      throw new Error('A CoCo tester is not the owner. Review CoCo TestFlight recipients.');
    }
  };
  const groups = await collect(get, `/v1/apps/${identity.appId}/betaGroups?limit=200`);
  for (const group of groups) {
    if (group.attributes?.isInternalGroup !== true || group.attributes.publicLinkEnabled === true) {
      throw new Error('CoCo has an external group or public link.');
    }
    checkTesters(await collect(get, `/v1/betaGroups/${encodeURIComponent(group.id)}/betaTesters?limit=200`));
  }
  // This also finds testers attached to the app without membership in our named group.
  const testers = await collect(get, `/v1/betaTesters?filter[apps]=${identity.appId}&limit=200`);
  checkTesters(testers);
  const builds = await collect(get, `/v1/apps/${identity.appId}/builds?limit=200`);
  for (const build of builds) {
    if (build.attributes?.version === buildNumber) throw new Error('This build number already exists. Choose a new number.');
    checkTesters(await collect(get, `/v1/builds/${encodeURIComponent(build.id)}/individualTesters?limit=200`));
  }
  return { appId: identity.appId, bundleId: identity.bundleId, internalGroups: groups.length, testers: testers.length };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  try {
    const result = await audit(appleClient(token(process.env)), process.env.COCO_TESTER_EMAIL, process.env.COCO_BUILD_NUMBER);
    console.log(`CoCo audience verified: ${result.internalGroups} internal groups; ${result.testers} testers (owner only or empty).`);
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}
