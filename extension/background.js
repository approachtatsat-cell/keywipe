// Starts KeyWipe through Chrome native messaging: no prompt.
// The port stays open while the lock runs, so Chrome doesn't end it early.
let port = null;
chrome.action.onClicked.addListener(() => {
  if (port) return;
  port = chrome.runtime.connectNative("com.tatsat.keywipe");
  port.onDisconnect.addListener(() => { void chrome.runtime.lastError; port = null; });
});
