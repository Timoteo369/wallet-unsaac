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

test('restaura solo deletedAt y updatedAt del propietario', async () => {
  const document = ownerDocument();
  await assertSucceeds(document.set(validDocument()));
  const created = (await document.get()).data();
  await assertSucceeds(document.update({
    deletedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  }));
  const deleted = (await document.get()).data();
  const outsider = environment.authenticatedContext('uid-other')
    .firestore().doc(path);
  await assertFails(outsider.update({
    deletedAt: null,
    updatedAt: serverTimestamp(),
  }));
  await assertFails(document.update({
    deletedAt: null,
    amount: 99,
    updatedAt: serverTimestamp(),
  }));
  await assertFails(document.update({
    deletedAt: null,
    createdBy: 'uid-other',
    updatedAt: serverTimestamp(),
  }));
  await assertFails(document.update({
    deletedAt: null,
    createdAt: firebase.firestore.Timestamp.fromDate(new Date('2020-01-01')),
    updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(document.update({
    deletedAt: null,
    updatedAt: serverTimestamp(),
  }));
  const restored = (await document.get()).data();
  assert.equal(restored.deletedAt, null);
  assert.equal(restored.amount, created.amount);
  assert.equal(restored.title, created.title);
  assert.ok(restored.createdAt.isEqual(created.createdAt));
  assert.equal(restored.createdBy, created.createdBy);
  assert.ok(restored.updatedAt.toMillis() >= deleted.updatedAt.toMillis());
  await assertFails(document.delete());
});

test('restaura documento eliminado anterior a la auditoría sin alterar finanzas', async () => {
  await environment.withSecurityRulesDisabled(async (context) => {
    await context.firestore().doc(path).set({
      title: 'Antiguo',
      category: 'Prueba',
      amount: 10,
      type: 'income',
      date: new Date('2026-12-08T00:00:00Z'),
      deletedAt: new Date('2026-12-09T00:00:00Z'),
    });
  });
  const document = ownerDocument();
  await assertSucceeds(document.update({
    deletedAt: null,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    createdBy: uid,
  }));
  const restored = (await document.get()).data();
  assert.equal(restored.deletedAt, null);
  assert.equal(restored.title, 'Antiguo');
  assert.equal(restored.amount, 10);
  assert.equal(restored.createdBy, uid);
  assert.ok(restored.createdAt instanceof firebase.firestore.Timestamp);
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

test('S9: propietario lee su transacción y otra cuenta no puede leerla', async () => {
  await assertSucceeds(ownerDocument().set(validDocument()));
  const own = await assertSucceeds(ownerDocument().get({source: 'server'}));
  assert.equal(own.data().amount, 10);
  const other = environment.authenticatedContext('other-user').firestore();
  await assertFails(other.doc(path).get({source: 'server'}));
});

test('S9: sin autenticación no hay lectura ni escritura', async () => {
  await assertSucceeds(ownerDocument().set(validDocument()));
  const guest = environment.unauthenticatedContext().firestore().doc(path);
  await assertFails(guest.get({source: 'server'}));
  await assertFails(guest.set(validDocument()));
});

test('S9: rechaza tipos incorrectos y fechas sin timestamp', async () => {
  for (const invalid of [{amount: '10'}, {date: '2026-12-08'}, {title: false}, {category: 5}]) {
    await assertFails(ownerDocument().set({...validDocument(), ...invalid}));
  }
});

test('S9: una cuenta no puede listar ni escribir en otra ruta', async () => {
  await assertSucceeds(ownerDocument().set(validDocument()));
  const other = environment.authenticatedContext('other-user').firestore();
  await assertFails(other.collection('users/' + uid + '/transactions').get({source: 'server'}));
  await assertFails(other.doc(path).update({amount: 22, updatedAt: serverTimestamp()}));
  const own = await assertSucceeds(ownerDocument().get({source:'server'}));
  assert.equal(own.data().amount, 10);
});

test('R-03: propietario no crea ni lee ni altera el documento padre', async () => {
  const parent = environment.authenticatedContext(uid).firestore().doc('users/' + uid);
  await assertFails(parent.set({rol:'admin',saldo:-1}));
  await assertFails(parent.get({source:'server'}));
  await environment.withSecurityRulesDisabled(async ctx => {
    await ctx.firestore().doc('users/' + uid).set({fixture:true});
  });
  await assertFails(parent.update({rol:'admin'}));
});
for (const actor of ['otra cuenta','anónimo']) {
  test('R-03: acceso al padre denegado para ' + actor, async () => {
    const db = (actor === 'anónimo' ? environment.unauthenticatedContext() : environment.authenticatedContext('other')).firestore();
    await assertFails(db.doc('users/' + uid).get({source:'server'}));
    await assertFails(db.doc('users/' + uid).set({rol:'admin'}));
  });
}
test('R-03: crea y lee un movimiento aunque el padre esté bloqueado', async () => {
  const tx = ownerDocument();
  await assertSucceeds(tx.set(validDocument()));
  assert.equal((await assertSucceeds(tx.get({source:'server'}))).data().amount,10);
});
for(const [label,patch] of [
  ['cero',{amount:0}],['límite superior',{amount:1000001}],
  ['título largo',{title:'x'.repeat(121)}],['categoría larga',{category:'x'.repeat(61)}],
  ['autor falso',{createdBy:'other'}],['creación falsa',{createdAt:new Date(2000,0,1)}],
  ['actualización falsa',{updatedAt:new Date(2000,0,1)}]
]){
  test('R-03: deniega ' + label,async()=>{
    await assertFails(ownerDocument().set({...validDocument(),...patch}));
  });
}
