{{flutter_js}}
{{flutter_build_config}}

// Start the app. Flutter's own service worker isn't used: offline support
// comes from sw.js, which scripts/build_web.sh generates for each build.
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
  },
});

// Lets the site (and Stockfish) work offline after the first visit.
// Needs https (or localhost); sw.js only exists in builds made with
// scripts/build_web.sh, so this quietly does nothing in `flutter run`.
if ('serviceWorker' in navigator) {
  navigator.serviceWorker.register('sw.js').catch(function () {});
}
