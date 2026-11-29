package dev.projectf.ui;

import static org.assertj.core.api.Assertions.assertThat;

import atlantafx.base.theme.PrimerLight;
import javafx.application.Application;
import javafx.scene.control.Label;
import javafx.stage.Stage;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.testfx.api.FxRobot;
import org.testfx.framework.junit5.ApplicationExtension;
import org.testfx.framework.junit5.Start;

@ExtendWith(ApplicationExtension.class)
final class AppTest {

  @Start
  void start(Stage stage) {
    new App().start(stage);
  }

  @Test
  void showsTheMainViewWithTheAtlantaFxTheme(FxRobot robot) {
    Label title = robot.lookup("#title").queryAs(Label.class);

    assertThat(title.isVisible()).isTrue();
    assertThat(title.getScene().getWindow().isShowing()).isTrue();
    assertThat(title.getText()).startsWith("Project-F ");
    assertThat(Application.getUserAgentStylesheet())
        .isEqualTo(new PrimerLight().getUserAgentStylesheet());
  }
}
