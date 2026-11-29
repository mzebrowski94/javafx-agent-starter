package dev.projectf.architecture;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import org.junit.jupiter.api.Test;

final class ClaudeMdBudgetTest {

  private static final int BUDGET = 6000;

  @Test
  void claudeMdStaysWithinItsCharacterBudget() throws IOException {
    String text =
        Files.readString(RepositoryRoot.path().resolve("CLAUDE.md"), StandardCharsets.UTF_8);
    int length = text.replace("\r", "").length();
    assertThat(length)
        .withFailMessage(
            "CLAUDE.md is %d/%d characters; delete a line that no longer changes agent behaviour;"
                + " do not shorten wording or move rules into another always-loaded file",
            length, BUDGET)
        .isLessThanOrEqualTo(BUDGET);
  }
}
