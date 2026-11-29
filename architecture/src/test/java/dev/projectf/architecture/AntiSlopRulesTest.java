package dev.projectf.architecture;

import static com.tngtech.archunit.base.DescribedPredicate.describe;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.classes;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noCodeUnits;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noFields;

import com.tngtech.archunit.base.DescribedPredicate;
import com.tngtech.archunit.core.domain.JavaClass;
import com.tngtech.archunit.core.domain.JavaModifier;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;
import java.util.List;
import java.util.Optional;
import java.util.OptionalDouble;
import java.util.OptionalInt;
import java.util.OptionalLong;
import java.util.Set;
import java.util.concurrent.TimeUnit;

@AnalyzeClasses(packages = ProjectCode.BASE_PACKAGE)
final class AntiSlopRulesTest {

  private static final Set<String> OPTIONAL_TYPES =
      Set.of(
          Optional.class.getName(),
          OptionalInt.class.getName(),
          OptionalLong.class.getName(),
          OptionalDouble.class.getName());

  private static final DescribedPredicate<JavaClass> AN_OPTIONAL =
      describe("an Optional", type -> OPTIONAL_TYPES.contains(type.getName()));

  private static final String OPTIONAL_INSTRUCTION =
      "take or store a @Nullable value, or overload the method; return Optional only from methods";

  @ArchTest
  static final ArchRule CONCRETE_CLASSES_ARE_FINAL =
      classes()
          .that()
          .areNotInterfaces()
          .and()
          .areNotEnums()
          .and()
          .areNotRecords()
          .and()
          .areNotAnonymousClasses()
          .and()
          .doNotHaveModifier(JavaModifier.ABSTRACT)
          .should()
          .haveModifier(JavaModifier.FINAL)
          .because(
              "declare the class final, or make it abstract or an interface if it is meant to be"
                  + " extended; do not leave a concrete class open");

  @ArchTest
  static final ArchRule NO_VAGUE_CLASS_NAMES =
      noClasses()
          .should()
          .haveNameMatching(".*(Util|Utils|Helper|Manager|Impl)")
          .because("name the class for what it does, or put the method on the type it works on");

  @ArchTest
  static final ArchRule NO_SLEEPING =
      noClasses()
          .should()
          .callMethodWhere(
              describe(
                  "the target is Thread.sleep or TimeUnit.sleep",
                  call ->
                      call.getName().equals("sleep")
                          && (call.getTargetOwner().isEquivalentTo(Thread.class)
                              || call.getTargetOwner().isEquivalentTo(TimeUnit.class))))
          .because(
              "wait for the event itself (a CountDownLatch, a CompletableFuture, or a direct"
                  + " executor in place of UiThread); do not sleep");

  @ArchTest
  static final ArchRule NO_OPTIONAL_FIELDS =
      noFields().should().haveRawType(AN_OPTIONAL).because(OPTIONAL_INSTRUCTION);

  @ArchTest
  static final ArchRule NO_OPTIONAL_PARAMETERS =
      noCodeUnits()
          .that()
          .doNotHaveModifier(JavaModifier.SYNTHETIC)
          .should()
          .haveRawParameterTypes(
              describe(
                  "an Optional among them",
                  (List<JavaClass> types) -> types.stream().anyMatch(AN_OPTIONAL)))
          .because(OPTIONAL_INSTRUCTION);

  private AntiSlopRulesTest() {}
}
