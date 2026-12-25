'use strict';
// Small in-memory Firestore for tests: only what index.js uses, but with the
// same semantics as the real one, so tests cannot pass on fake behaviour.
const DELETE = Symbol('delete');

// Keys that would reach Object.prototype instead of the document.
const UNSAFE_KEYS = new Set(['__proto__', 'constructor', 'prototype']);

const isMap = (value) => value !== null && typeof value === 'object' &&
  [Object.prototype, null].includes(Object.getPrototypeOf(value));

// Deep copy of maps and arrays; other values (sentinels, Timestamps) as is.
function clone(value) {
  if (Array.isArray(value)) return value.map(clone);
  if (!isMap(value)) return value;
  return Object.fromEntries(Object.entries(value).map(([key, item]) => [key, clone(item)]));
}

// Sets [value] at the dotted [path] inside [target], creating maps on the way.
function setPath(target, path, value) {
  const keys = path.split('.');
  if (keys.some((key) => UNSAFE_KEYS.has(key))) throw new Error(`Unsafe field path: ${path}`);
  let node = target;
  for (const key of keys.slice(0, -1)) {
    if (!isMap(node[key])) node[key] = {};
    node = node[key];
  }
  const last = keys.at(-1);
  if (value === DELETE) delete node[last];
  else node[last] = clone(value);
}

// set(..., {merge: true}): nested maps are merged, not replaced.
function deepMerge(target, patch) {
  for (const [key, value] of Object.entries(patch)) {
    if (UNSAFE_KEYS.has(key)) throw new Error(`Unsafe field name: ${key}`);
    if (value === DELETE) delete target[key];
    else if (isMap(value) && isMap(target[key])) deepMerge(target[key], value);
    else target[key] = clone(value);
  }
}

class FakeFirestore {
  constructor(docs = {}) {
    this.docs = new Map();
    this.clock = 0;
    for (const [path, data] of Object.entries(docs)) this.write(path, data);
  }

  write(path, data) { this.docs.set(path, { data: clone(data), version: ++this.clock }); }
  data(path) { return clone(this.docs.get(path)?.data); }

  merge(path, patch) {
    const next = this.data(path) || {};
    deepMerge(next, patch);
    this.write(path, next);
  }

  // update(): top-level keys replace whole fields; dotted keys reach into maps.
  patch(path, fields) {
    const next = this.data(path);
    for (const [key, value] of Object.entries(fields)) setPath(next, key, value);
    this.write(path, next);
  }

  doc(path) {
    const parts = path.split('/');
    const db = this;
    return {
      path, id: parts.at(-1),
      get parent() {
        return {
          id: parts.at(-2),
          parent: parts.length > 2 ? db.doc(parts.slice(0, -2).join('/')) : null,
        };
      },
      collection: (name) => db.collection(`${path}/${name}`),
      get: async () => db.snapshot(path),
      set: async (data, options) => {
        if (options?.merge) db.merge(path, data);
        else db.write(path, data);
      },
      update: async (fields, precondition) => {
        const current = db.docs.get(path);
        // Real codes: 5 NOT_FOUND, 9 FAILED_PRECONDITION.
        if (!current) throw Object.assign(new Error('NOT_FOUND'), { code: 5 });
        if (precondition && precondition.lastUpdateTime !== current.version) {
          throw Object.assign(new Error('FAILED_PRECONDITION'), { code: 9 });
        }
        db.patch(path, fields);
      },
      delete: async () => { db.docs.delete(path); },
    };
  }

  snapshot(path) {
    const entry = this.docs.get(path);
    const data = entry && clone(entry.data);
    return {
      id: path.split('/').at(-1), ref: this.doc(path), exists: Boolean(entry),
      updateTime: entry?.version,
      // A fresh copy each call, like the real data().
      data: () => clone(data),
      get: (key) => clone(key.split('.').reduce((node, part) => node?.[part], data)),
    };
  }

  // Every builder call returns a new query, as in Firestore.
  query(matches, { max = Infinity, after = '' } = {}) {
    const next = (change) => this.query(matches, { max, after, ...change });
    return {
      where: (field, op, value) => {
        if (op !== '==') throw new Error(`The fake supports only ==, not ${op}`);
        return this.query((path) => matches(path) &&
          this.docs.get(path)?.data?.[field] === value, { max, after });
      },
      orderBy: () => next({}),
      limit: (n) => next({ max: n }),
      startAfter: (cursor) => next({ after: cursor.path || cursor.ref.path }),
      get: async () => {
        const docs = [...this.docs.keys()].filter((path) => matches(path) && path > after)
          .sort().slice(0, max).map((path) => this.snapshot(path));
        return { docs, size: docs.length, empty: docs.length === 0 };
      },
    };
  }

  collection(path) {
    const depth = path.split('/').length + 1;
    return {
      ...this.query((p) => p.startsWith(`${path}/`) && p.split('/').length === depth),
      doc: (id) => this.doc(`${path}/${id}`),
    };
  }

  collectionGroup(name) { return this.query((path) => path.split('/').at(-2) === name); }

  // Writes are staged and applied only when [work] succeeds, all together.
  async runTransaction(work) {
    const writes = [];
    const result = await work({
      get: (ref) => ref.get(),
      set: (ref, data, options) => { writes.push(() => ref.set(data, options)); },
      update: (ref, fields) => { writes.push(() => ref.update(fields)); },
      delete: (ref) => { writes.push(() => ref.delete()); },
    });
    for (const apply of writes) await apply();
    return result;
  }
}

module.exports = { FakeFirestore, DELETE };
