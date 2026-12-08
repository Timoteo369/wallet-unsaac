import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import assert from 'node:assert/strict';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import firebase from 'firebase/compat/app';
import 'firebase/compat/firestore';

const projectId = 'demo-wallet-unsaac-s5-rules';
const uid = 'uid-owner';
const path = `users/${uid}/transactions/tx-audit`;
const serverTimestamp = () => firebase.firestore.FieldValue.serverTimestamp();
const validDocument = () => ({
  title: 'Ingreso de prueba',
  category: 'Prueba',
  amount: 10,
  type: 'income',
  date: new Date('2026-12-08T00:00:00.000Z'),
  deletedAt: null,
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  createdBy: uid,
});

let environment;
const ownerDocument = () => environment.authenticatedContext(uid).firestore().doc(path);

before(async () => {
  environment = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

beforeEach(async () => {
  await environment.clearFirestore();
});

after(async () => {
  await environment?.cleanup();
});

test('permite crear y actualizar con serverTimestamp, conservando autor y creación', async () => {
  const document = ownerDocument();
  await assertSucceeds(document.set(validDocument()));
  const created = (await document.get()).data();
  assert.equal(created.createdBy, uid);
  assert.ok(created.createdAt instanceof firebase.firestore.Timestamp);
  assert.ok(created.updatedAt instanceof firebase.firestore.Timestamp);
  assert.ok(created.createdAt.isEqual(created.updatedAt));

  await new Promise((resolve) => setTimeout(resolve, 20));
  await assertSucceeds(document.update({
    title: 'Ingreso editado',
    amount: 18.75,
    updatedAt: serverTimestamp(),
  }));
  const updated = (await document.get()).data();
  assert.equal(updated.title, 'Ingreso editado');
  assert.equal(updated.amount, 18.75);
  assert.ok(updated.createdAt.isEqual(created.createdAt));
  assert.equal(updated.createdBy, uid);
  assert.ok(updated.updatedAt.toMillis() > created.updatedAt.toMillis());
});

test('rechaza falsificar createdBy con el resto de campos válidos', async () => {
  const document = ownerDocument();
  await assertSucceeds(document.set(validDocument()));
  await assertFails(document.update({
    createdBy: 'uid-otro',
    updatedAt: serverTimestamp(),
  }));
  assert.equal((await document.get()).data().createdBy, uid);
});

test('rechaza cambiar createdAt aunque updatedAt use hora del servidor', async () => {
  const document = ownerDocument();
  await assertSucceeds(document.set(validDocument()));
  const original = (await document.get()).data().createdAt;
  await assertFails(document.update({
    createdAt: firebase.firestore.Timestamp.fromDate(new Date('2020-01-01T00:00:00Z')),
    updatedAt: serverTimestamp(),
  }));
  assert.ok((await document.get()).data().createdAt.isEqual(original));
});

test('borrado lógico conserva autor y creación, pero deniega borrado físico', async () => {
  const document = ownerDocument();
  await assertSucceeds(document.set(validDocument()));
  const original = (await document.get()).data();
  await assertSucceeds(document.update({
    deletedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  }));
  const deleted = (await document.get()).data();
  assert.ok(deleted.deletedAt instanceof firebase.firestore.Timestamp);
  assert.ok(deleted.createdAt.isEqual(original.createdAt));
  assert.equal(deleted.createdBy, uid);
  await assertFails(document.delete());
});

test('migra un documento antiguo en la primera actualización autorizada', async () => {
  await environment.withSecurityRulesDisabled(async (context) => {
    await context.firestore().doc(path).set({
      title: 'Antiguo',
      category: 'Prueba',
      amount: 10,
      type: 'income',
      date: new Date('2026-12-08T00:00:00.000Z'),
    });
  });
  const document = ownerDocument();
  await assertSucceeds(document.update({
    title: 'Migrado',
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    createdBy: uid,
    deletedAt: null,
  }));
  const migrated = (await document.get()).data();
  assert.equal(migrated.title, 'Migrado');
  assert.equal(migrated.createdBy, uid);
  assert.ok(migrated.createdAt instanceof firebase.firestore.Timestamp);
});

test('aísla usuarios y rechaza monto, tipo y campo extra inválidos', async () => {
  const document = ownerDocument();
  await assertSucceeds(document.set(validDocument()));
  const outsider = environment.authenticatedContext('uid-other').firestore();
  await assertFails(outsider.collection(`users/${uid}/transactions`).get());
  await assertFails(document.update({ amount: -1, updatedAt: serverTimestamp() }));
  await assertFails(document.update({ type: 'other', updatedAt: serverTimestamp() }));
  await assertFails(document.update({ unexpected: true, updatedAt: serverTimestamp() }));
});
