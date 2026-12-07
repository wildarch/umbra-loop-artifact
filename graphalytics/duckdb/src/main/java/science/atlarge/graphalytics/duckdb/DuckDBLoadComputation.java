package science.atlarge.graphalytics.duckdb;

import org.apache.commons.exec.CommandLine;
import org.apache.commons.exec.DefaultExecutor;
import org.apache.commons.exec.Executor;
import org.apache.commons.exec.PumpStreamHandler;
import org.apache.commons.exec.util.StringUtils;
import org.apache.logging.log4j.LogManager;
import org.apache.logging.log4j.Logger;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Comparator;
import java.util.stream.Stream;
import java.sql.SQLException;
import java.sql.Statement;

public class DuckDBLoadComputation {
    protected final Logger LOG = LogManager.getLogger();

    protected Statement statement;
    protected String verticesFilePath;
    protected String edgesFilePath;
    protected boolean directed;
    protected boolean weighted;
    /** Private temporary directory (under java.io.tmpdir, i.e. $TMPDIR) holding the database. */
    protected Path tempDir;

    public DuckDBLoadComputation(Statement statement, String verticesFilePath, String edgesFilePath, boolean directed, boolean weighted) {
        this.statement = statement;
        this.verticesFilePath = verticesFilePath;
        this.edgesFilePath = edgesFilePath;
        this.directed = directed;
        this.weighted = weighted;
    }

    /**
     * @return the path of the database file created by {@link #load()}.
     */
    public Path getDatabasePath() {
        return tempDir.resolve("graphalytics.duckdb");
    }

    public void load() throws SQLException {
        // A fresh directory per loaded graph, so that concurrent benchmarks cannot clash.
        try {
            tempDir = Files.createTempDirectory("graphalytics-duckdb-");
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
        CommandLine commandLine = new CommandLine("bin/py/load.py");
        commandLine.addArgument(getDatabasePath().toString());
        commandLine.addArgument("--vertices");
        commandLine.addArgument(verticesFilePath);
        commandLine.addArgument("--edges");
        commandLine.addArgument(edgesFilePath);
        if (weighted) {
            commandLine.addArgument("--weighted");
        }
        if (!directed) {
            commandLine.addArgument("--undirected");
        }

        String commandString = StringUtils.toString(commandLine.toStrings(), " ");
        LOG.info(String.format("Execute loader with command-line: [%s]", commandString));

        Executor executor = new DefaultExecutor();
        executor.setStreamHandler(new PumpStreamHandler(System.out, System.err));
        executor.setExitValue(0);
        int code = 0;
        try {
            code = executor.execute(commandLine);
            if (code != 0) {
                throw new RuntimeException("Failed to execute");
            }
        } catch (IOException | RuntimeException e) {
            // Graphalytics does not call deleteGraph for a graph that failed to load.
            try {
                unload();
            } catch (IOException suppressed) {
                e.addSuppressed(suppressed);
            }
            throw e instanceof RuntimeException ? (RuntimeException) e : new RuntimeException(e);
        }
    }

    public void unload() throws IOException {
        if (tempDir == null) {
            return;
        }
        try (Stream<Path> paths = Files.walk(tempDir)) {
            for (Path p : (Iterable<Path>) paths.sorted(Comparator.reverseOrder())::iterator) {
                Files.deleteIfExists(p);
            }
        }
        tempDir = null;
    }

}
