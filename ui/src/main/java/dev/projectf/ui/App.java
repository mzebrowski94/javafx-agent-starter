package dev.projectf.ui;

import atlantafx.base.theme.PrimerLight;
import dev.projectf.core.appinfo.AppInfoSource;
import dev.projectf.ui.main.MainView;
import dev.projectf.viewmodel.main.MainViewModel;
import javafx.application.Application;
import javafx.scene.Scene;
import javafx.stage.Stage;

public final class App extends Application {

  private static final double WIDTH = 640;
  private static final double HEIGHT = 400;

  @Override
  public void start(Stage stage) {
    Application.setUserAgentStylesheet(new PrimerLight().getUserAgentStylesheet());
    MainViewModel viewModel = new MainViewModel(AppInfoSource.fromManifest());
    MainView view = new MainView(viewModel);
    stage.titleProperty().bind(viewModel.titleProperty());
    stage.setScene(new Scene(view.root(), WIDTH, HEIGHT));
    stage.show();
  }
}
