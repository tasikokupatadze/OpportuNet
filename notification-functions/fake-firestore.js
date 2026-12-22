'use strict';
// Small in-memory Firestore for tests: only what index.js uses.
const DELETE = Symbol('delete');
const clone = (value) => ({ ...value });

class FakeFirestore {
  constructor(docs = {}) {
    this.docs = new Map();
    this.clock = 0;
    for (const [path, data] of Object.entries(docs)) this.write(path, data);
  }

  write(path, data) { this.docs.set(path, { data: clone(data), version: ++this.clock }); }
  data(path) { return this.docs.get(path)?.data; }

  merge(path, patch) {
    const next = clone(this.data(path) || {});
    for (const [key, value] of Object.entries(patch)) {
      if (value === DELETE) delete next[key];
      else next[key] = value;
    }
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
      update: async (patch, precondition) => {
        const current = db.docs.get(path);
        // Real codes: 5 NOT_FOUND, 9 FAILED_PRECONDITION.
        if (!current) throw Object.assign(new Error('NOT_FOUND'), { code: 5 });
        if (precondition && precondition.lastUpdateTime !== current.version) {
          throw Object.assign(new Error('FAILED_PRECONDITION'), { code: 9 });
        }
        db.merge(path, patch);
      },
      delete: async () => { db.docs.delete(path); },
    };
  }

  snapshot(path) {
    const entry = this.docs.get(path);
    const data = entry && clone(entry.data);
    return {
      id: path.split('/').at(-1), ref: this.doc(path), exists: Boolean(entry),
      updateTime: entry?.version, data: () => data, get: (key) => data?.[key],
    };
  }

  query(matches) {
    let max = Infinity;
    let after = '';
    const api = {
      orderBy: () => api,
      limit: (n) => { max = n; return api; },
      startAfter: (cursor) => { after = cursor.path || cursor.ref.path; return api; },
      get: async () => {
        const docs = [...this.docs.keys()].filter((path) => matches(path) && path > after)
          .sort().slice(0, max).map((path) => this.snapshot(path));
        return { docs, size: docs.length, empty: docs.length === 0 };
      },
    };
    return api;
  }

  collection(path) {
    const depth = path.split('/').length + 1;
    return {
      ...this.query((p) => p.startsWith(`${path}/`) && p.split('/').length === depth),
      doc: (id) => this.doc(`${path}/${id}`),
    };
  }

  collectionGroup(name) { return this.query((path) => path.split('/').at(-2) === name); }

  async runTransaction(work) {
    return work({
      get: (ref) => ref.get(),
      set: (ref, data, options) => { ref.set(data, options); },
      delete: (ref) => { ref.delete(); },
    });
  }
}

module.exports = { FakeFirestore, DELETE };
