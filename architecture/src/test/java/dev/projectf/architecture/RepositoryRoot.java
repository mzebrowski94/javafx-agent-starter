package dev.projectf.architecture;

import java.nio.file.Files;
import java.nio.file.Path;
import org.jspecify.annotations.Nullable;

final class RepositoryRoot {

  private RepositoryRoot() {}

  static Path path() {
    Path start = Path.of("").toAbsolutePath();
    for (@Nullable Path dir = start; dir != null; dir = dir.getParent()) {
      if (Files.isDirectory(dir.resolve(".mvn"))) {
        return dir;
      }
    }
    throw new IllegalStateException(
        "No .mvn directory in " + start + " or above it; run the build from inside the repository");
  }
}
