// Color the page for the theme before the app starts, as iOS may keep the
// status bar's first color: the theme chosen in the settings
// (lib/app/theme_mode.dart), else the system's. The colors are the token bg, as
// in index.html, which loads this file before its body is drawn (the CSP allows
// no inline scripts). PageBackground (lib/platform/page_background) takes over
// once the app runs.
{
  let theme;
  try {
    theme = window.localStorage.getItem('yumdoor.state.settings.theme-mode');
  } catch (error) {
    // Storage blocked: the system's theme applies.
  }
  const backgrounds = { light: '#faf6ee', dark: '#161913' };
  if (!Object.hasOwn(backgrounds, theme ?? '')) {
    theme = window.matchMedia('(prefers-color-scheme: dark)').matches
      ? 'dark'
      : 'light';
  }
  const background = backgrounds[theme];
  // For the loading screen's colors in index.html.
  document.documentElement.dataset.theme = theme;
  document.documentElement.style.setProperty('--page-background', background);
  document
    .querySelector('meta[name="theme-color"]')
    ?.setAttribute('content', background);
}
