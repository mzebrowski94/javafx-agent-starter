package dev.projectf.viewmodel.main;

import dev.projectf.core.appinfo.AppInfo;
import dev.projectf.core.appinfo.AppInfoSource;
import javafx.beans.property.ReadOnlyStringProperty;
import javafx.beans.property.ReadOnlyStringWrapper;

public final class MainViewModel {

  private final ReadOnlyStringWrapper title = new ReadOnlyStringWrapper();

  public MainViewModel(AppInfoSource appInfoSource) {
    AppInfo appInfo = appInfoSource.appInfo();
    title.set(appInfo.name() + " " + appInfo.version());
  }

  public ReadOnlyStringProperty titleProperty() {
    return title.getReadOnlyProperty();
  }
}
