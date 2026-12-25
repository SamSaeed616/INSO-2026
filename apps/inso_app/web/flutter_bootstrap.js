{{flutter_js}}
{{flutter_build_config}}

window.insoSplash?.setStage(0.28);
try {
  Promise.resolve(_flutter.loader.load({
    config: { canvasKitBaseUrl: "canvaskit/" },
    onEntrypointLoaded: async (engineInitializer) => {
      try {
        window.insoSplash?.setStage(0.62);
        const appRunner = await engineInitializer.initializeEngine();
        window.insoSplash?.setStage(0.88);
        await appRunner.runApp();
      } catch { window.insoSplash?.fail(); }
    },
  })).catch(() => window.insoSplash?.fail());
} catch { window.insoSplash?.fail(); }
