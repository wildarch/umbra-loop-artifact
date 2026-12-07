package science.atlarge.graphalytics.umbra;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.Properties;

public class UmbraUtil {

    public static Connection getConnection(UmbraConfiguration config) throws SQLException, ClassNotFoundException {
        Class.forName("org.postgresql.ds.PGSimpleDataSource");

        Properties props = new Properties();
        String databaseName = "postgres";
        String endPoint = "jdbc:postgresql://localhost:" + config.getServerPort() + "/";
        String password = "postgres";
        String userName = "postgres";
        props.setProperty("jdbcUrl", endPoint);
        //props.setProperty("dataSource.databaseName", databaseName);
        props.setProperty("dataSource.assumeMinServerVersion", "9.0");
        props.setProperty("dataSource.ssl", "false");
        props.setProperty("user", userName);
        props.setProperty("password", password);
        // Use the simple query protocol. With the extended protocol (pgjdbc's
        // default, even for statements without parameters) Umbra picks worse
        // plans for some queries, e.g. WITH LOOP PageRank on datagen-7_8-zf
        // runs ~1.8x slower. Parameters are interpolated client-side instead.
        props.setProperty("preferQueryMode", "simple");
        Connection conn = DriverManager.getConnection(endPoint, props);
        return conn;
    }

}
