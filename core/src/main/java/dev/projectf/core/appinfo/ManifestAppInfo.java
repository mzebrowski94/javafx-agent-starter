package dev.projectf.core.appinfo;

import java.util.Objects;

final class ManifestAppInfo implements AppInfoSource {

  private static final String UNPACKAGED_NAME = "Project-F";
  private static final String UNPACKAGED_VERSION = "dev";

  @Override
  public AppInfo appInfo() {
    Package manifestPackage = ManifestAppInfo.class.getPackage();
    return new AppInfo(
        Objects.requireNonNullElse(manifestPackage.getImplementationTitle(), UNPACKAGED_NAME),
        Objects.requireNonNullElse(manifestPackage.getImplementationVersion(), UNPACKAGED_VERSION));
  }
}
