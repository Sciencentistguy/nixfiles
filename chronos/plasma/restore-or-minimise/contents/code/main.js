function isMaximised(window) {
  const area = workspace.clientArea(KWin.MaximizeArea, window);
  const frame = window.frameGeometry;
  return frame.width >= area.width && frame.height >= area.height;
}

function restoreOrMinimise() {
  const window = workspace.activeWindow;
  if (!window || !window.normalWindow) {
    return;
  }
  if (isMaximised(window)) {
    window.setMaximize(false, false);
  } else if (window.tile) {
    window.tile = null;
  } else if (window.minimizable) {
    window.minimized = true;
  }
}

registerShortcut(
  "Restore or minimise window",
  "Restore or minimise window",
  "Meta+Down",
  restoreOrMinimise,
);
