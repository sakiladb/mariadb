# Build-time check, sourced by docker-entrypoint.sh as the last init file (it
# must not be executable: it relies on the entrypoint's docker_process_sql and
# `set -e`). It runs against the freshly loaded database, before the entrypoint
# stops its temporary server, and fails the image build unless the result is
# the Sakila this image promises: exactly 16 tables + 7 views, with data in them.

sakila_objects="$(docker_process_sql --skip-column-names --batch -e \
	"SELECT CONCAT(COALESCE(SUM(table_type = 'BASE TABLE'), 0), ',', COALESCE(SUM(table_type = 'VIEW'), 0))
	   FROM information_schema.tables WHERE table_schema = 'sakila'")"
sakila_rows="$(docker_process_sql --skip-column-names --batch -e \
	"SELECT CONCAT((SELECT COUNT(*) FROM sakila.actor), ',', (SELECT COUNT(*) FROM sakila.film_text))")"

echo "sakila tables,views: ${sakila_objects} (expected 16,7); actor,film_text rows: ${sakila_rows} (expected 200,1000)"
if [ "${sakila_objects}" != "16,7" ]; then
	echo "sakila assert FAILED: unexpected sakila object count" >&2
	exit 1
fi
if [ "${sakila_rows}" != "200,1000" ]; then
	echo "sakila assert FAILED: unexpected sakila row counts" >&2
	exit 1
fi

# Marker for the Dockerfile, which fails the build if this check never ran.
touch /tmp/sakila-assert.ok
echo "sakila assert OK"
