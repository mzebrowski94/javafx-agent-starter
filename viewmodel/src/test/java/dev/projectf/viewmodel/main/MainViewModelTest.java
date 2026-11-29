package dev.projectf.viewmodel.main;

import static org.assertj.core.api.Assertions.assertThat;

import dev.projectf.core.appinfo.AppInfo;
import org.junit.jupiter.api.Test;

final class MainViewModelTest {

  @Test
  void showsTheAppNameAndVersionAsTheTitle() {
    MainViewModel viewModel = new MainViewModel(() -> new AppInfo("Project-F", "1.2.3"));

    assertThat(viewModel.titleProperty().get()).isEqualTo("Project-F 1.2.3");
  }
}
