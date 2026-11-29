package dev.projectf.core.appinfo;

/// Tells the application its own name and version.
public interface AppInfoSource {

  /// Reads the name and version from the manifest of the jar this module ships in.
  static AppInfoSource fromManifest() {
    return new ManifestAppInfo();
  }

  AppInfo appInfo();
}
