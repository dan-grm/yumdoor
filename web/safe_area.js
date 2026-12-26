// Let the installed app cover the whole screen, also behind the home indicator:
// it then draws up to the edges itself and keeps its content clear of them
// (SafeAreaInsets, lib/platform/safe_area). In a browser tab, the browser keeps
// doing that.
//
// Flutter replaces the viewport tag with its own when it starts, so the new one
// is changed, too, before the browser lays out the page again.
{
  const installed =
    window.navigator.standalone === true ||
    window.matchMedia('(display-mode: standalone)').matches;
  const cover = () => {
    const viewport = document.querySelector('meta[name="viewport"]');
    if (viewport && !viewport.content.includes('viewport-fit')) {
      viewport.content += ', viewport-fit=cover';
    }
  };
  if (installed) {
    cover();
    new MutationObserver(cover).observe(document.head, { childList: true });
  }
}
