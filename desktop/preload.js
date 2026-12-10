/* The only door between the page and the computer: one call that the main process checks and answers. */
const { contextBridge, ipcRenderer } = require("electron");
contextBridge.exposeInMainWorld("MasroufDesktop", {
  call: (cmd, args) => ipcRenderer.invoke("masrouf", String(cmd), args || {})
});
