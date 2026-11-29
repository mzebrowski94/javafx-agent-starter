package dev.projectf.architecture;

import static com.tngtech.archunit.base.DescribedPredicate.describe;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;
import static dev.projectf.architecture.ProjectCode.MAIN_CODE;
import static dev.projectf.architecture.ProjectCode.VIEWS;

import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;
import dev.projectf.ui.fx.FxUiThread;
import java.util.Set;

@AnalyzeClasses(packages = ProjectCode.BASE_PACKAGE)
final class UiRulesTest {

  private static final Set<String> LISTENER_METHODS = Set.of("addListener", "subscribe");

  @ArchTest
  static final ArchRule ONLY_THE_COMPOSITION_ROOT_REACHES_CORE =
      noClasses()
          .that(MAIN_CODE)
          .and()
          .resideInAPackage(ProjectCode.UI_PACKAGE + "..")
          .and()
          .resideOutsideOfPackage(ProjectCode.UI_PACKAGE)
          .should()
          .dependOnClassesThat()
          .resideInAPackage("dev.projectf.core..")
          .because(
              "reach core through the View's ViewModel and let the composition root App wire core"
                  + " into it; do not use core types in a View");

  @ArchTest
  static final ArchRule ONLY_FX_UI_THREAD_CALLS_RUN_LATER =
      noClasses()
          .that()
          .doNotHaveFullyQualifiedName(FxUiThread.class.getName())
          .should()
          .callMethod("javafx.application.Platform", "runLater", Runnable.class.getName())
          .because(
              "hand the task to the UiThread port, whose only adapter is FxUiThread; do not call"
                  + " Platform.runLater");

  @ArchTest
  static final ArchRule VIEWS_DO_NOT_LISTEN =
      noClasses()
          .that(VIEWS)
          .should()
          .callMethodWhere(
              describe(
                  "the target is addListener or subscribe",
                  call -> LISTENER_METHODS.contains(call.getName())))
          .because("bind to a ViewModel property; move the reaction into the ViewModel");

  private UiRulesTest() {}
}
