import test from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPairSync, verify } from 'node:crypto';
import { appleClient, audit, collect, identity, token } from '../TestFlight.mjs';

const owner = 'owner@example.invalid';
const person = email => ({ id: email, attributes: { email } });
function fixture({ groups = [], testers = [], builds = [], groupTesters = {}, individuals = {}, bundleId = identity.bundleId } = {}) {
  return async path => {
    if (path === `/v1/apps/${identity.appId}`) return { data: { id: identity.appId, attributes: { bundleId } } };
    if (path.startsWith(`/v1/apps/${identity.appId}/betaGroups?`)) return { data: groups };
    if (path.startsWith('/v1/betaTesters?')) return { data: testers };
    if (path.startsWith(`/v1/apps/${identity.appId}/builds?`)) return { data: builds };
    const group = path.match(/^\/v1\/betaGroups\/([^/]+)\/betaTesters/);
    if (group) return { data: groupTesters[group[1]] || [] };
    const build = path.match(/^\/v1\/builds\/([^/]+)\/individualTesters/);
    if (build) return { data: individuals[build[1]] || [] };
    throw new Error(`Unexpected request: ${path}`);
  };
}
const internal = { id: 'personal', attributes: { isInternalGroup: true, publicLinkEnabled: false } };

test('first upload permits zero testers without declaring an invitation', async () => {
  assert.equal((await audit(fixture(), owner, '1')).testers, 0);
});
test('owner-only default and personal groups pass', async () => {
  const result = await audit(fixture({ groups: [internal, { ...internal, id: 'default' }], testers: [person(owner)],
    groupTesters: { personal: [person(owner)], default: [person(owner)] } }), owner, '2');
  assert.equal(result.internalGroups, 2);
});
test('wrong app, missing owner and duplicate build block upload', async () => {
  await assert.rejects(audit(fixture({ bundleId: 'com.example.nava' }), owner, '1'), /Bundle ID/);
  await assert.rejects(audit(fixture(), '', '1'), /COCO_TESTER_EMAIL/);
  await assert.rejects(audit(fixture({ builds: [{ id: 'old', attributes: { version: '1' } }] }), owner, '1'), /already exists/);
});
test('external and public groups block upload even when empty', async () => {
  for (const attributes of [{ isInternalGroup: false }, { isInternalGroup: true, publicLinkEnabled: true }]) {
    await assert.rejects(audit(fixture({ groups: [{ id: 'bad', attributes }] }), owner, '1'), /external group/);
  }
});
test('other recipients in any group, app or individual build block upload', async () => {
  const stranger = person('other@example.invalid');
  for (const data of [
    { groups: [internal], groupTesters: { personal: [stranger] } },
    { testers: [stranger] },
    { builds: [{ id: 'old', attributes: { version: '1' } }], individuals: { old: [stranger] } },
    { testers: [{ id: 'missing-email', attributes: {} }] },
  ]) await assert.rejects(audit(fixture(data), owner, '2'), /not the owner/);
});
test('pagination visits later recipients and rejects cycles', async () => {
  const rows = await collect(async p => p === '/first' ? { data: [1], links: { next: '/second' } } : { data: [2] }, '/first');
  assert.deepEqual(rows, [1, 2]);
  await assert.rejects(collect(async () => ({ data: [], links: { next: '/first' } }), '/first'), /Repeated/);
});
test('API errors and off-host pagination fail without sending credentials', async () => {
  let requests = 0;
  const get = appleClient('private-token', async () => { requests++; return { ok: false, status: 403 }; });
  await assert.rejects(get('https://example.invalid/v1/apps'), /pagination URL/);
  assert.equal(requests, 0);
  await assert.rejects(get('/v1/apps'), /HTTP 403/);
});
test('ES256 token has a verifiable 64-byte signature and ten-minute expiry', () => {
  const { privateKey, publicKey } = generateKeyPairSync('ec', { namedCurve: 'prime256v1' });
  const jwt = token({ APP_STORE_CONNECT_KEY_ID: 'test-key', APP_STORE_CONNECT_ISSUER_ID: 'test-issuer',
    APP_STORE_CONNECT_PRIVATE_KEY: privateKey.export({ format: 'pem', type: 'pkcs8' }) }, 1000);
  const [header, payload, signature] = jwt.split('.');
  assert.equal(JSON.parse(Buffer.from(payload, 'base64url')).exp, 1600);
  assert.equal(Buffer.from(signature, 'base64url').length, 64);
  assert.ok(verify('sha256', Buffer.from(`${header}.${payload}`), { key: publicKey, dsaEncoding: 'ieee-p1363' }, Buffer.from(signature, 'base64url')));
});
