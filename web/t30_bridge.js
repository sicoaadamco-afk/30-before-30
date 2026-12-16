// Bridge between the Flutter app and the Claude artifact host.
// When the page runs as a Claude artifact, entries are saved to the viewer's
// private space (data/users/<id>/...), so the same journal opens on any device.
// Everywhere else every call resolves null and the app stays local-only.
(function () {
  var state = { ready: null, db: null, base: null, downloads: null };
  function withTimeout(promise, ms) {
    return Promise.race([promise, new Promise(function (r) { setTimeout(function () { r(null); }, ms); })]);
  }
  function retryOnce(fn) {
    return fn().catch(function (e) {
      if (e && e.code === 'unavailable') {
        return new Promise(function (r) { setTimeout(r, 400 + Math.random() * 800); }).then(fn);
      }
      throw e;
    });
  }
  async function connect() {
    if (!window.claude || typeof window.claude.use !== 'function') return null;
    var db = await withTimeout(window.claude.use('db'), 12000);
    var user = await withTimeout(window.claude.use('user'), 12000);
    if (!db || !user) return null;
    var id = await withTimeout(user.id(), 12000);
    if (!id) return null;
    state.db = db;
    state.base = db.doc('data/users/' + id + '/journey');
    try { state.downloads = await withTimeout(window.claude.use('downloads'), 5000); } catch (e) { state.downloads = null; }
    return id;
  }
  function col(name) { return state.base.collection(name); }

  window.t30 = {
    // Resolves the viewer id, or null when cloud saving is unavailable.
    init: function () {
      if (!state.ready) state.ready = connect().catch(function () { return null; });
      return state.ready;
    },
    // All documents of a collection, as a JSON array of {id, data}.
    list: async function (name) {
      var out = [], last = null;
      for (;;) {
        var q = col(name).orderBy('k');
        if (last !== null) q = q.where('k', '>', last);
        var snap = await retryOnce(function () { return q.limit(500).get(); });
        snap.docs.forEach(function (d) { out.push({ id: d.id, data: d.data() }); });
        if (snap.size < 500) break;
        last = snap.docs[snap.docs.length - 1].data().k;
      }
      return JSON.stringify(out);
    },
    put: function (name, id, json) {
      return retryOnce(function () { return col(name).doc(id).set(JSON.parse(json)); }).then(function () { return 'ok'; });
    },
    remove: function (name, id) {
      return retryOnce(function () { return col(name).doc(id).delete(); }).then(function () { return 'ok'; });
    },
    getMeta: async function () {
      var snap = await retryOnce(function () { return state.base.get(); });
      return snap.exists ? JSON.stringify(snap.data()) : null;
    },
    setMeta: function (json) {
      return retryOnce(function () { return state.base.set(JSON.parse(json)); }).then(function () { return 'ok'; });
    },
    // Calls back with a JSON array of {type, id, data} for changes made elsewhere.
    watch: function (name, callback) {
      col(name).onSnapshot(function (snap) {
        if (snap.metadata.fromCache) return;
        var changes = snap.docChanges().filter(function (c) { return !c.doc.metadata.hasPendingWrites; })
          .map(function (c) { return { type: c.type, id: c.doc.id, data: c.type === 'removed' ? null : c.doc.data() }; });
        if (changes.length) callback(JSON.stringify(changes));
      }, function () { /* listener ended; the next app start syncs again */ });
    },
    canDownload: function () { return !!state.downloads; },
    download: async function (filename, base64, mime) {
      if (!state.downloads) return 'unavailable';
      var bin = atob(base64), bytes = new Uint8Array(bin.length);
      for (var i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
      try {
        await state.downloads.save({ filename: filename, data: new Blob([bytes], { type: mime }) });
        return 'ok';
      } catch (e) { return 'declined'; }
    }
  };
})();
