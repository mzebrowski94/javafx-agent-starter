package dev.projectf.ui.main;

import atlantafx.base.theme.Styles;
import dev.projectf.viewmodel.main.MainViewModel;
import javafx.scene.Parent;
import javafx.scene.control.Label;
import javafx.scene.layout.StackPane;

public final class MainView {

  private final Parent root;

  public MainView(MainViewModel viewModel) {
    Label title = new Label();
    title.setId("title");
    title.getStyleClass().add(Styles.TITLE_1);
    title.textProperty().bind(viewModel.titleProperty());
    root = new StackPane(title);
  }

  public Parent root() {
    return root;
  }
}
