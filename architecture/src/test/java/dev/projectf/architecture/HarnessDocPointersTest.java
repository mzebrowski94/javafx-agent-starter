package dev.projectf.architecture;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import org.junit.jupiter.api.Test;

final class HarnessDocPointersTest {

  private static final String HARNESS_DOC = "docs/harness.md";
  private static final List<String> COLUMNS = List.of("Practice", "Why", "Where it lives", "Kind");
  private static final Set<String> KINDS = Set.of("build", "test", "prose");
  private static final Pattern CELL_SEPARATOR = Pattern.compile("(?<!\\\\)\\|");
  private static final Pattern DIVIDER_ROW = Pattern.compile("^\\|[\\s:|-]+\\|$");
  private static final Pattern POINTER = Pattern.compile("`([^`]+)`");
  private static final Pattern HEADING = Pattern.compile("^#{1,6}\\s+(.+?)\\s*$");
  private static final Pattern NOT_IN_ANCHOR = Pattern.compile("[^\\p{L}\\p{N} _-]");

  @Test
  void harnessDocListsPracticesInFourColumns() throws IOException {
    List<List<String>> rows = rows();
    List<String> problems = new ArrayList<>();
    if (rows.isEmpty()) {
      problems.add(
          HARNESS_DOC
              + " lists no practices; add a table with the columns "
              + String.join(" | ", COLUMNS));
    }
    for (List<String> row : rows) {
      if (row.size() != COLUMNS.size()) {
        problems.add(
            rowName(row)
                + " has "
                + row.size()
                + " cells; write it as | "
                + String.join(" | ", COLUMNS)
                + " | and do not use | inside a cell");
      }
    }
    assertThat(problems).withFailMessage("%s", String.join("\n", problems)).isEmpty();
  }

  @Test
  void everyHarnessDocRowHasAKnownKind() throws IOException {
    List<String> problems = new ArrayList<>();
    for (List<String> row : rows()) {
      String kind = row.getLast();
      if (row.size() == COLUMNS.size() && !KINDS.contains(kind)) {
        problems.add(
            rowName(row)
                + ": Kind '"
                + kind
                + "' is not build, test or prose; use build or test when a file enforces the"
                + " practice, prose only when nothing does");
      }
    }
    assertThat(problems).withFailMessage("%s", String.join("\n", problems)).isEmpty();
  }

  @Test
  void everyHarnessDocPointerExists() throws IOException {
    Path root = RepositoryRoot.path().toRealPath();
    List<String> problems = new ArrayList<>();
    for (List<String> row : rows()) {
      if (row.size() == COLUMNS.size()) {
        problems.addAll(brokenPointers(root, row));
      }
    }
    assertThat(problems).withFailMessage("%s", String.join("\n", problems)).isEmpty();
  }

  private static List<List<String>> rows() throws IOException {
    Path doc = RepositoryRoot.path().resolve(HARNESS_DOC);
    List<List<String>> rows = new ArrayList<>();
    for (String raw : Files.readAllLines(doc, StandardCharsets.UTF_8)) {
      String line = raw.strip();
      if (!line.startsWith("|") || !line.endsWith("|") || line.length() < 2) {
        continue;
      }
      List<String> cells = cells(line);
      if (!DIVIDER_ROW.matcher(line).matches() && !cells.equals(COLUMNS)) {
        rows.add(cells);
      }
    }
    return rows;
  }

  private static List<String> cells(String line) {
    String inner = line.substring(1, line.length() - 1);
    return Arrays.stream(CELL_SEPARATOR.split(inner, -1)).map(String::strip).toList();
  }

  private static String rowName(List<String> row) {
    return HARNESS_DOC + " row '" + row.getFirst() + "'";
  }

  private static List<String> brokenPointers(Path root, List<String> row) throws IOException {
    String whereItLives = row.get(2);
    Matcher pointers = POINTER.matcher(whereItLives);
    List<String> problems = new ArrayList<>();
    boolean any = false;
    while (pointers.find()) {
      any = true;
      String pointer = pointers.group(1);
      if (!pointsAtSomething(root, pointer)) {
        problems.add(
            rowName(row)
                + ": '"
                + pointer
                + "' does not exist; point it at the file that enforces the practice or delete"
                + " the row");
      }
    }
    if (!any) {
      problems.add(
          rowName(row)
              + ": 'Where it lives' names no file; put the repo-relative path of the file that"
              + " enforces the practice in backticks or delete the row");
    }
    return problems;
  }

  private static boolean pointsAtSomething(Path root, String pointer) throws IOException {
    int hash = pointer.indexOf('#');
    String path = hash < 0 ? pointer : pointer.substring(0, hash);
    Path target = root.resolve(path).normalize();
    if (!target.startsWith(root) || !Files.exists(target)) {
      return false;
    }
    String actual = root.relativize(target.toRealPath()).toString().replace('\\', '/');
    if (!actual.equals(stripTrailingSlash(path))) {
      return false;
    }
    return hash < 0 || anchors(target).contains(pointer.substring(hash + 1));
  }

  private static String stripTrailingSlash(String path) {
    return path.endsWith("/") ? path.substring(0, path.length() - 1) : path;
  }

  private static Set<String> anchors(Path markdown) throws IOException {
    if (!Files.isRegularFile(markdown)) {
      return Set.of();
    }
    return Files.readAllLines(markdown, StandardCharsets.UTF_8).stream()
        .map(HEADING::matcher)
        .filter(Matcher::matches)
        .map(heading -> anchor(heading.group(1)))
        .collect(Collectors.toUnmodifiableSet());
  }

  private static String anchor(String heading) {
    String lower = heading.toLowerCase(Locale.ROOT);
    return NOT_IN_ANCHOR.matcher(lower).replaceAll("").replace(' ', '-');
  }
}
