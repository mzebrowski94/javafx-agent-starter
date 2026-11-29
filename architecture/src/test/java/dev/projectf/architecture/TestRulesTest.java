package dev.projectf.architecture;

import static com.tngtech.archunit.base.DescribedPredicate.describe;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.methods;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;
import static dev.projectf.architecture.ProjectCode.TEST_CODE;

import com.tngtech.archunit.base.DescribedPredicate;
import com.tngtech.archunit.core.domain.JavaAccess;
import com.tngtech.archunit.core.domain.JavaClass;
import com.tngtech.archunit.core.domain.JavaModifier;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;
import java.util.Set;
import org.assertj.core.api.AbstractDoubleAssert;
import org.assertj.core.api.AbstractFloatAssert;
import org.junit.platform.commons.annotation.Testable;

@AnalyzeClasses(packages = ProjectCode.BASE_PACKAGE)
final class TestRulesTest {

  private static final Set<String> TESTFX_ALLOWLIST = Set.of("dev.projectf.ui.AppTest");

  private static final DescribedPredicate<JavaClass> NOT_PUBLIC_MAIN_CODE =
      describe(
          "are main code and not public",
          javaClass ->
              ProjectCode.isMainCode(javaClass)
                  && !javaClass.getModifiers().contains(JavaModifier.PUBLIC));

  private static final DescribedPredicate<JavaAccess<?>> NOT_PUBLIC_MEMBER_OF_MAIN_CODE =
      describe(
          "the target is a member of main code that is not public",
          access ->
              ProjectCode.isMainCode(access.getTargetOwner())
                  && access
                      .getTarget()
                      .resolveMember()
                      .filter(member -> !member.getModifiers().contains(JavaModifier.PUBLIC))
                      .isPresent());

  @ArchTest
  static final ArchRule ASSERTJ_ONLY =
      noClasses()
          .should()
          .dependOnClassesThat()
          .haveFullyQualifiedName("org.junit.jupiter.api.Assertions")
          .orShould()
          .dependOnClassesThat()
          .resideInAnyPackage("org.junit", "junit.framework..", "org.hamcrest..")
          .because(
              "assert with AssertJ's assertThat; do not use JUnit, JUnit 3 or Hamcrest"
                  + " assertions");

  @ArchTest
  static final ArchRule TEST_NAMES_ARE_SENTENCES =
      methods()
          .that()
          .areMetaAnnotatedWith(Testable.class)
          .should()
          .haveNameMatching("^(?!test[A-Z0-9])[a-z][a-z0-9]*([A-Z][a-z0-9]*){2,}$")
          .because(
              "name the test as a sentence of at least three words about the behaviour, e.g."
                  + " showsTheAppNameAsTheTitle; do not start it with 'test'");

  @ArchTest
  static final ArchRule NO_DISPLAY_NAMES =
      noClasses()
          .should()
          .dependOnClassesThat()
          .haveFullyQualifiedName("org.junit.jupiter.api.DisplayName")
          .orShould()
          .dependOnClassesThat()
          .haveFullyQualifiedName("org.junit.jupiter.api.DisplayNameGeneration")
          .because("put the description into the test method's name; do not add @DisplayName");

  @ArchTest
  static final ArchRule NO_SKIPPED_TESTS =
      noClasses()
          .should()
          .dependOnClassesThat()
          .haveFullyQualifiedName("org.junit.jupiter.api.Disabled")
          .orShould()
          .dependOnClassesThat()
          .haveFullyQualifiedName("org.junit.jupiter.api.Assumptions")
          .because("make the test pass or delete it; do not disable or skip it");

  @ArchTest
  static final ArchRule FLOATS_ARE_COMPARED_WITH_A_TOLERANCE =
      noClasses()
          .should()
          .callMethodWhere(
              describe(
                  "the target is isEqualTo on a double or float assertion",
                  call ->
                      call.getName().equals("isEqualTo")
                          && (call.getTargetOwner().isAssignableTo(AbstractDoubleAssert.class)
                              || call.getTargetOwner().isAssignableTo(AbstractFloatAssert.class))))
          .because(
              "use isCloseTo(expected, within(tolerance)); do not compare floating-point values"
                  + " with isEqualTo");

  @ArchTest
  static final ArchRule NO_MOCKITO =
      noClasses()
          .should()
          .dependOnClassesThat()
          .resideInAPackage("org.mockito..")
          .because(
              "write a fake that implements the port, in the test package; adding Mockito is a"
                  + " human decision");

  @ArchTest
  static final ArchRule TESTFX_ONLY_IN_THE_ALLOWLIST =
      noClasses()
          .that(
              describe(
                  "are not in the TestFX allowlist " + TESTFX_ALLOWLIST,
                  (JavaClass javaClass) -> !TESTFX_ALLOWLIST.contains(javaClass.getName())))
          .should()
          .dependOnClassesThat()
          .resideInAPackage("org.testfx..")
          .because(
              "test the behaviour in a ViewModel test without the FX toolkit; do not add a TestFX"
                  + " test (the allowlist in this rule is a human decision)");

  @ArchTest
  static final ArchRule VIEWMODEL_TESTS_ARE_BLACK_BOX =
      noClasses()
          .that(TEST_CODE)
          .and()
          .resideInAPackage("dev.projectf.viewmodel..")
          .should()
          .accessTargetWhere(NOT_PUBLIC_MEMBER_OF_MAIN_CODE)
          .orShould()
          .dependOnClassesThat(NOT_PUBLIC_MAIN_CODE)
          .because(
              "test through the public API, as a caller from another package would; do not"
                  + " widen a member or use a package-private one for the test");

  private TestRulesTest() {}
}
