package dev.projectf.architecture;

import static com.tngtech.archunit.base.DescribedPredicate.describe;

import com.tngtech.archunit.base.DescribedPredicate;
import com.tngtech.archunit.core.domain.JavaClass;
import dev.projectf.ui.App;

final class ProjectCode {

  static final String BASE_PACKAGE = "dev.projectf";
  static final String UI_PACKAGE = "dev.projectf.ui";
  static final String UI_ADAPTER_PACKAGE = "dev.projectf.ui.fx";

  static final DescribedPredicate<JavaClass> TEST_CODE =
      describe("are test code", ProjectCode::isTestCode);

  static final DescribedPredicate<JavaClass> MAIN_CODE =
      describe("are main code", javaClass -> !isTestCode(javaClass));

  static final DescribedPredicate<JavaClass> NOT_COMPOSITION_ROOT =
      describe(
          "are not the composition root " + App.class.getSimpleName(),
          javaClass -> !isCompositionRoot(javaClass));

  static final DescribedPredicate<JavaClass> VIEWS =
      describe(
          "are Views (main code in a package under "
              + UI_PACKAGE
              + " other than "
              + UI_ADAPTER_PACKAGE
              + ")",
          ProjectCode::isView);

  private ProjectCode() {}

  static boolean isProjectClass(JavaClass javaClass) {
    String packageName = javaClass.getPackageName();
    return packageName.equals(BASE_PACKAGE) || packageName.startsWith(BASE_PACKAGE + ".");
  }

  static boolean isMainCode(JavaClass javaClass) {
    return isProjectClass(javaClass) && !isTestCode(javaClass);
  }

  static boolean isView(JavaClass javaClass) {
    String packageName = javaClass.getPackageName();
    return !isTestCode(javaClass)
        && packageName.startsWith(UI_PACKAGE + ".")
        && !packageName.equals(UI_ADAPTER_PACKAGE)
        && !packageName.startsWith(UI_ADAPTER_PACKAGE + ".");
  }

  private static boolean isTestCode(JavaClass javaClass) {
    return javaClass
        .getSource()
        .map(source -> source.getUri().toString())
        .filter(uri -> uri.contains("/test-classes/") || uri.contains("-tests.jar!"))
        .isPresent();
  }

  private static boolean isCompositionRoot(JavaClass javaClass) {
    String name = javaClass.getName();
    return name.equals(App.class.getName()) || name.startsWith(App.class.getName() + "$");
  }
}
