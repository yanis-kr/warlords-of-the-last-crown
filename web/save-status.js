(() => {
  const timeoutMs = 5000;
  const retryMs = 50;

  async function readDigest(path) {
    // Godot mounts its Emscripten IDBFS at /userfs. Reading the committed
    // file here confirms persistence beyond the in-memory Godot filesystem.
    const db = await new Promise((resolve, reject) => {
      const request = indexedDB.open('/userfs');
      request.onupgradeneeded = () => request.transaction.abort();
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    try {
      const contents = await new Promise((resolve, reject) => {
        const transaction = db.transaction('FILE_DATA', 'readonly');
        const request = transaction.objectStore('FILE_DATA').get(path);
        transaction.oncomplete = () => resolve(request.result?.contents);
        transaction.onabort = () => reject(transaction.error);
      });
      if (!contents) return '';
      const digest = await crypto.subtle.digest('SHA-256', contents);
      return Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, '0')).join('');
    } finally {
      db.close();
    }
  }

  const latest = {};
  window.confirmCampaignSave = (path, expectedDigest, automatic = false) => {
    const key = automatic ? "campaignAutosave" : "campaignSave";
    const result = { done: false, saved: false };
    latest[key] = result;
    const finish = saved => {
      if (result.done) return;
      clearTimeout(deadline);
      result.saved = saved;
      result.done = true;
      if (latest[key] === result) document.documentElement.dataset[key] = saved ? 'confirmed' : 'unconfirmed';
    };
    const deadline = setTimeout(() => finish(false), timeoutMs);
    document.documentElement.dataset[key] = 'pending';
    (async () => {
      while (!result.done) {
        if (await readDigest(path) === expectedDigest) {
          finish(true);
          break;
        }
        await new Promise(resolve => setTimeout(resolve, retryMs));
      }
    })().catch(() => finish(false));
    return result;
  };
})();
