package dev.projectf.architecture;

import static com.tngtech.archunit.base.DescribedPredicate.describe;
import static com.tngtech.archunit.lang.conditions.ArchConditions.onlyHaveDependenciesWhere;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.classes;
import static com.tngtech.archunit.library.dependencies.SlicesRuleDefinition.slices;
import static dev.projectf.architecture.ProjectCode.MAIN_CODE;
import static dev.projectf.architecture.ProjectCode.NOT_COMPOSITION_ROOT;

import com.tngtech.archunit.base.DescribedPredicate;
import com.tngtech.archunit.core.domain.Dependency;
import com.tngtech.archunit.core.domain.JavaClass;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;
import com.tngtech.archunit.library.dependencies.SliceAssignment;
import com.tngtech.archunit.library.dependencies.SliceIdentifier;

@AnalyzeClasses(packages = ProjectCode.BASE_PACKAGE)
final class FenceRulesTest {

  private static final DescribedPredicate<Dependency> FENCED =
      describe(
          "the target is in the same package, outside dev.projectf, an interface (port), a record,"
              + " an enum or an exception, or a View's target is its ViewModel",
          FenceRulesTest::crossesNoFence);

  @ArchTest
  static final ArchRule ONLY_PORTS_RECORDS_ENUMS_AND_EXCEPTIONS_CROSS_PACKAGES =
      classes()
          .that(MAIN_CODE)
          .and(NOT_COMPOSITION_ROOT)
          .should(onlyHaveDependenciesWhere(FENCED))
          .because(
              "depend on an interface (port) instead and let the composition root App wire in the"
                  + " class; do not make a class public to use it from another package");

  @ArchTest
  static final ArchRule NO_CYCLES_BETWEEN_PACKAGES =
      slices()
          .assignedFrom(new MainCodePackages())
          .should()
          .beFreeOfCycles()
          .because(
              "move the type both packages need into its own package, or turn one dependency"
                  + " around with an interface; do not let packages depend on each other in a"
                  + " circle");

  private FenceRulesTest() {}

  private static boolean crossesNoFence(Dependency dependency) {
    JavaClass origin = dependency.getOriginClass();
    JavaClass target = dependency.getTargetClass().getBaseComponentType();
    return !ProjectCode.isProjectClass(target)
        || target.getPackageName().equals(origin.getPackageName())
        || target.isInterface()
        || target.isRecord()
        || target.isEnum()
        || target.isAssignableTo(Throwable.class)
        || isViewModelOfView(origin, target);
  }

  private static boolean isViewModelOfView(JavaClass origin, JavaClass target) {
    return ProjectCode.isView(origin)
        && target.getPackageName().startsWith("dev.projectf.viewmodel.")
        && target.getSimpleName().endsWith("ViewModel");
  }

  private static final class MainCodePackages implements SliceAssignment {

    @Override
    public SliceIdentifier getIdentifierOf(JavaClass javaClass) {
      return ProjectCode.isMainCode(javaClass)
          ? SliceIdentifier.of(javaClass.getPackageName())
          : SliceIdentifier.ignore();
    }

    @Override
    public String getDescription() {
      return "packages of main code";
    }
  }
}
