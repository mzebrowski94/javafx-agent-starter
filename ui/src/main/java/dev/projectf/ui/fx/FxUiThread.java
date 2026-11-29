package dev.projectf.ui.fx;

import dev.projectf.viewmodel.UiThread;
import javafx.application.Platform;

public final class FxUiThread implements UiThread {

  @Override
  public void execute(Runnable task) {
    Platform.runLater(task);
  }
}
